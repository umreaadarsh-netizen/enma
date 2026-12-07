import 'dart:convert';
import 'dart:io';

import 'package:geolocator/geolocator.dart';
import 'package:gpx/gpx.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/route_point.dart';
import '../models/run_record.dart';
import 'elevation_smoother.dart';
import 'unit_formatter.dart';

/// Imports runs from GPX files and exports all runs to a local JSON backup file.
abstract final class GpxBackupService {
  /// Parses a GPX file into one or more [RunRecord] objects.
  static Future<List<RunRecord>> parseGpxFile(
    String filePath, {
    required double weightKg,
  }) async {
    final xml = await File(filePath).readAsString();
    final gpx = GpxReader().fromString(xml);
    final runs = <RunRecord>[];

    for (final trk in gpx.trks) {
      final rawPts = <Wpt>[];
      for (final seg in trk.trksegs) {
        rawPts.addAll(seg.trkpts);
      }
      final run = _buildRunFromWaypoints(
        rawPts,
        title: (trk.name?.trim().isNotEmpty ?? false)
            ? trk.name!.trim()
            : 'Imported GPX Run',
        weightKg: weightKg,
      );
      if (run != null) runs.add(run);
    }

    if (runs.isEmpty && gpx.rtes.isNotEmpty) {
      for (final rte in gpx.rtes) {
        final run = _buildRunFromWaypoints(
          rte.rtepts,
          title: (rte.name?.trim().isNotEmpty ?? false)
              ? rte.name!.trim()
              : 'Imported GPX Route',
          weightKg: weightKg,
        );
        if (run != null) runs.add(run);
      }
    }

    if (runs.isEmpty && gpx.wpts.length >= 2) {
      final run = _buildRunFromWaypoints(
        gpx.wpts,
        title: 'Imported GPX Run',
        weightKg: weightKg,
      );
      if (run != null) runs.add(run);
    }

    if (runs.isEmpty) {
      throw const FormatException('No valid GPS track points found in GPX file.');
    }

    return runs;
  }

  static RunRecord? _buildRunFromWaypoints(
    List<Wpt> wpts, {
    required String title,
    required double weightKg,
  }) {
    final valid = wpts.where((w) => w.lat != null && w.lon != null).toList();
    if (valid.length < 2) return null;

    final smoother = ElevationSmoother();
    final points = <RoutePoint>[];
    var totalDistance = 0.0;
    final fallbackStart = DateTime.now();

    for (var i = 0; i < valid.length; i++) {
      final w = valid[i];
      final lat = w.lat!;
      final lng = w.lon!;
      final alt = w.ele ?? 0.0;
      smoother.addSample(alt);

      if (i > 0) {
        final prev = points[i - 1];
        totalDistance += Geolocator.distanceBetween(
          prev.latitude,
          prev.longitude,
          lat,
          lng,
        );
      }

      final ts = w.time ?? fallbackStart.add(Duration(seconds: i * 5));
      points.add(
        RoutePoint(
          latitude: lat,
          longitude: lng,
          altitude: alt,
          accuracy: 5.0,
          speed: 0.0,
          timestamp: ts,
        ),
      );
    }

    final startedAt = points.first.timestamp;
    final endedAt = points.last.timestamp;
    var durationSec = endedAt.difference(startedAt).inSeconds;
    if (durationSec <= 0) {
      // Fallback ~6:00/km if GPX had no timestamps.
      durationSec = ((totalDistance / 1000.0) * 360).round().clamp(1, 86400);
    }
    final avgPace =
        totalDistance > 0 ? durationSec / (totalDistance / 1000.0) : 0.0;

    return RunRecord(
      title: title,
      startedAt: startedAt,
      endedAt: endedAt,
      distanceMeters: totalDistance,
      durationSeconds: durationSec,
      avgPaceSecondsPerKm: avgPace,
      elevationGainMeters: smoother.totalGainMeters,
      maxElevationMeters: smoother.maxElevationMeters,
      steps: (totalDistance / 0.78).round(),
      calories: UnitFormatter.estimateCalories(
        distanceMeters: totalDistance,
        weightKg: weightKg,
      ),
      points: points,
      isImported: true,
    );
  }

  /// Writes all runs to a formatted JSON backup file and returns its file path.
  static Future<String> exportBackupJson(List<RunRecord> runs) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filePath = p.join(dir.path, 'enma_backup_$stamp.json');

    final payload = {
      'app': 'ENMA',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'runCount': runs.length,
      'runs': runs.map((r) => r.toJson()).toList(),
    };

    const encoder = JsonEncoder.withIndent('  ');
    await File(filePath).writeAsString(encoder.convert(payload), flush: true);
    return filePath;
  }
}
