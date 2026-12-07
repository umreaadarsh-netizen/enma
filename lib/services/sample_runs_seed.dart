import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../models/route_point.dart';
import '../models/run_record.dart';
import '../services/unit_formatter.dart';

/// Generates realistic sample runs for debug testing without going outside.
abstract final class SampleRunsSeed {
  static List<RunRecord> buildSampleRuns({double weightKg = 70.0}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 6, 45);

    return [
      _makeLoopRun(
        title: 'Morning Tempo 5K',
        startedAt: today,
        targetDistanceKm: 5.15,
        paceSecPerKm: 282, // 4:42 /km
        baseLat: 37.7694,
        baseLng: -122.4862,
        radiusLat: 0.0068,
        radiusLng: 0.0085,
        baseAlt: 24,
        altSwing: 18,
        weightKg: weightKg,
      ),
      _makeLoopRun(
        title: 'Park Endurance 10K',
        startedAt: today.subtract(const Duration(days: 1, hours: -11)),
        targetDistanceKm: 10.24,
        paceSecPerKm: 304, // 5:04 /km
        baseLat: 37.7720,
        baseLng: -122.4750,
        radiusLat: 0.0115,
        radiusLng: 0.0160,
        baseAlt: 38,
        altSwing: 42,
        weightKg: weightKg,
      ),
      _makeLoopRun(
        title: 'Fast 1K Intervals',
        startedAt: today.subtract(const Duration(days: 2)),
        targetDistanceKm: 3.40,
        paceSecPerKm: 256, // 4:16 /km
        baseLat: 37.7650,
        baseLng: -122.4680,
        radiusLat: 0.0045,
        radiusLng: 0.0060,
        baseAlt: 16,
        altSwing: 9,
        weightKg: weightKg,
      ),
      _makeLoopRun(
        title: 'Hill Climb Progression',
        startedAt: today.subtract(const Duration(days: 4)),
        targetDistanceKm: 7.45,
        paceSecPerKm: 326, // 5:26 /km
        baseLat: 37.7600,
        baseLng: -122.4580,
        radiusLat: 0.0082,
        radiusLng: 0.0105,
        baseAlt: 55,
        altSwing: 68,
        weightKg: weightKg,
      ),
      _makeLoopRun(
        title: 'Shakeout Recovery Jog',
        startedAt: today.subtract(const Duration(days: 8)),
        targetDistanceKm: 4.10,
        paceSecPerKm: 345, // 5:45 /km
        baseLat: 37.7810,
        baseLng: -122.4910,
        radiusLat: 0.0052,
        radiusLng: 0.0070,
        baseAlt: 12,
        altSwing: 14,
        weightKg: weightKg,
      ),
    ];
  }

  static RunRecord _makeLoopRun({
    required String title,
    required DateTime startedAt,
    required double targetDistanceKm,
    required double paceSecPerKm,
    required double baseLat,
    required double baseLng,
    required double radiusLat,
    required double radiusLng,
    required double baseAlt,
    required double altSwing,
    required double weightKg,
  }) {
    const numPoints = 120;
    final rawCoords = <(double lat, double lng, double alt)>[];

    for (var i = 0; i < numPoints; i++) {
      final t = (i / (numPoints - 1)) * 2 * math.pi;
      // Figure-eight / stadium-like organic loop
      final wobble = 1.0 + 0.16 * math.sin(3 * t);
      final lat = baseLat + radiusLat * math.sin(t) * wobble;
      final lng = baseLng + radiusLng * math.cos(t) * (1.0 + 0.1 * math.cos(2 * t));
      final alt = baseAlt +
          altSwing * (0.5 + 0.5 * math.sin(t - math.pi / 3)) +
          3.0 * math.sin(4 * t);
      rawCoords.add((lat, lng, alt));
    }

    // Measure raw path length and scale coordinate offsets to match targetDistanceKm.
    var rawLength = 0.0;
    for (var i = 1; i < rawCoords.length; i++) {
      rawLength += Geolocator.distanceBetween(
        rawCoords[i - 1].$1,
        rawCoords[i - 1].$2,
        rawCoords[i].$1,
        rawCoords[i].$2,
      );
    }
    final scale = rawLength > 0 ? (targetDistanceKm * 1000.0) / rawLength : 1.0;

    final scaledPoints = <RoutePoint>[];
    var totalDist = 0.0;
    var elevGain = 0.0;
    var maxElev = double.negativeInfinity;

    final totalSeconds = (targetDistanceKm * paceSecPerKm).round();

    for (var i = 0; i < rawCoords.length; i++) {
      final lat = baseLat + (rawCoords[i].$1 - baseLat) * scale;
      final lng = baseLng + (rawCoords[i].$2 - baseLng) * scale;
      final alt = rawCoords[i].$3;
      if (alt > maxElev) maxElev = alt;

      if (i > 0) {
        final prev = scaledPoints[i - 1];
        totalDist += Geolocator.distanceBetween(
          prev.latitude,
          prev.longitude,
          lat,
          lng,
        );
        final diff = alt - prev.altitude;
        if (diff > 0) elevGain += diff;
      }

      final ts = startedAt.add(
        Duration(
          seconds: ((i / (numPoints - 1)) * totalSeconds).round(),
        ),
      );
      scaledPoints.add(
        RoutePoint(
          latitude: lat,
          longitude: lng,
          altitude: alt,
          accuracy: 6.0,
          speed: 1000.0 / paceSecPerKm,
          timestamp: ts,
        ),
      );
    }

    final endedAt = startedAt.add(Duration(seconds: totalSeconds));
    final avgPace = totalDist > 0 ? totalSeconds / (totalDist / 1000.0) : paceSecPerKm;
    final steps = (totalDist / 0.78).round();
    final calories = UnitFormatter.estimateCalories(
      distanceMeters: totalDist,
      weightKg: weightKg,
    );

    return RunRecord(
      title: title,
      startedAt: startedAt,
      endedAt: endedAt,
      distanceMeters: totalDist,
      durationSeconds: totalSeconds,
      avgPaceSecondsPerKm: avgPace,
      elevationGainMeters: elevGain,
      maxElevationMeters: maxElev,
      steps: steps,
      calories: calories,
      points: scaledPoints,
    );
  }
}
