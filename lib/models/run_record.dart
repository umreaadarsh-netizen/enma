import 'package:geolocator/geolocator.dart';

import 'route_point.dart';
import 'run_split.dart';

/// Persisted run entity with summary metrics and full GPS route.
class RunRecord {
  const RunRecord({
    this.id,
    required this.title,
    required this.startedAt,
    required this.endedAt,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.avgPaceSecondsPerKm,
    required this.elevationGainMeters,
    required this.maxElevationMeters,
    required this.steps,
    required this.calories,
    required this.points,
    this.photoPath,
    this.isImported = false,
  });

  final int? id;
  final String title;
  final DateTime startedAt;
  final DateTime endedAt;
  final double distanceMeters;
  final int durationSeconds;
  final double avgPaceSecondsPerKm;
  final double elevationGainMeters;
  final double maxElevationMeters;
  final int steps;
  final int calories;
  final List<RoutePoint> points;
  final String? photoPath;
  final bool isImported;

  double get distanceKm => distanceMeters / 1000.0;

  RunRecord copyWith({
    int? id,
    String? title,
    DateTime? startedAt,
    DateTime? endedAt,
    double? distanceMeters,
    int? durationSeconds,
    double? avgPaceSecondsPerKm,
    double? elevationGainMeters,
    double? maxElevationMeters,
    int? steps,
    int? calories,
    List<RoutePoint>? points,
    String? photoPath,
    bool? isImported,
  }) {
    return RunRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      avgPaceSecondsPerKm: avgPaceSecondsPerKm ?? this.avgPaceSecondsPerKm,
      elevationGainMeters: elevationGainMeters ?? this.elevationGainMeters,
      maxElevationMeters: maxElevationMeters ?? this.maxElevationMeters,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      points: points ?? this.points,
      photoPath: photoPath ?? this.photoPath,
      isImported: isImported ?? this.isImported,
    );
  }

  Map<String, Object?> toDbMap() => {
        if (id != null) 'id': id,
        'title': title,
        'started_at_ms': startedAt.millisecondsSinceEpoch,
        'ended_at_ms': endedAt.millisecondsSinceEpoch,
        'distance_meters': distanceMeters,
        'duration_seconds': durationSeconds,
        'avg_pace_sec_per_km': avgPaceSecondsPerKm,
        'elevation_gain_meters': elevationGainMeters,
        'max_elevation_meters': maxElevationMeters,
        'steps': steps,
        'calories': calories,
        'photo_path': photoPath,
        'is_imported': isImported ? 1 : 0,
      };

  factory RunRecord.fromDbMap(
    Map<String, Object?> map, {
    List<RoutePoint> points = const [],
  }) =>
      RunRecord(
        id: (map['id'] as num?)?.toInt(),
        title: (map['title'] as String?) ?? 'Run',
        startedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['started_at_ms'] as num).toInt(),
        ),
        endedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['ended_at_ms'] as num).toInt(),
        ),
        distanceMeters: (map['distance_meters'] as num).toDouble(),
        durationSeconds: (map['duration_seconds'] as num).toInt(),
        avgPaceSecondsPerKm: (map['avg_pace_sec_per_km'] as num).toDouble(),
        elevationGainMeters: (map['elevation_gain_meters'] as num).toDouble(),
        maxElevationMeters: (map['max_elevation_meters'] as num).toDouble(),
        steps: (map['steps'] as num).toInt(),
        calories: (map['calories'] as num).toInt(),
        photoPath: map['photo_path'] as String?,
        isImported: ((map['is_imported'] as num?)?.toInt() ?? 0) == 1,
        points: points,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
        'avgPaceSecondsPerKm': avgPaceSecondsPerKm,
        'elevationGainMeters': elevationGainMeters,
        'maxElevationMeters': maxElevationMeters,
        'steps': steps,
        'calories': calories,
        'isImported': isImported,
        'points': points.map((p) => p.toJson()).toList(),
      };

  factory RunRecord.fromJson(Map<String, dynamic> json) => RunRecord(
        title: (json['title'] as String?) ?? 'Run',
        startedAt: DateTime.parse(json['startedAt'] as String),
        endedAt: DateTime.parse(json['endedAt'] as String),
        distanceMeters: (json['distanceMeters'] as num).toDouble(),
        durationSeconds: (json['durationSeconds'] as num).toInt(),
        avgPaceSecondsPerKm: (json['avgPaceSecondsPerKm'] as num).toDouble(),
        elevationGainMeters: (json['elevationGainMeters'] as num).toDouble(),
        maxElevationMeters: (json['maxElevationMeters'] as num).toDouble(),
        steps: (json['steps'] as num).toInt(),
        calories: (json['calories'] as num).toInt(),
        isImported: (json['isImported'] as bool?) ?? false,
        points: ((json['points'] as List<dynamic>?) ?? const [])
            .map((e) => RoutePoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  /// Computes per-unit splits (1000m for km, 1609.344m for miles) from route points.
  List<RunSplit> computeSplits({double splitSizeMeters = 1000.0}) {
    if (points.length < 2 || distanceMeters < 50) {
      if (distanceMeters <= 0) return const [];
      return [
        RunSplit(
          splitNumber: 1,
          distanceMeters: distanceMeters,
          durationSeconds: durationSeconds,
          paceSecondsPerKm: avgPaceSecondsPerKm,
          elevationDiffMeters: elevationGainMeters,
        ),
      ];
    }

    final splits = <RunSplit>[];
    var splitIndex = 1;
    var splitStartDist = 0.0;
    var accumulatedDist = 0.0;
    var splitStartTime = points.first.timestamp;
    var splitStartAlt = points.first.altitude;

    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final segDist = Geolocator.distanceBetween(
        prev.latitude,
        prev.longitude,
        curr.latitude,
        curr.longitude,
      );
      accumulatedDist += segDist;

      while (accumulatedDist - splitStartDist >= splitSizeMeters) {
        final targetTotalDist = splitStartDist + splitSizeMeters;
        final overshoot = accumulatedDist - targetTotalDist;
        final ratio = segDist > 0 ? 1.0 - (overshoot / segDist) : 1.0;
        final segMillis =
            curr.timestamp.difference(prev.timestamp).inMilliseconds;
        final interpTime = prev.timestamp.add(
          Duration(milliseconds: (segMillis * ratio).round()),
        );
        final interpAlt =
            prev.altitude + ((curr.altitude - prev.altitude) * ratio);
        final splitSec =
            interpTime.difference(splitStartTime).inSeconds.clamp(1, 86400);
        final pacePerKm = splitSec / (splitSizeMeters / 1000.0);

        splits.add(
          RunSplit(
            splitNumber: splitIndex++,
            distanceMeters: splitSizeMeters,
            durationSeconds: splitSec,
            paceSecondsPerKm: pacePerKm,
            elevationDiffMeters: interpAlt - splitStartAlt,
          ),
        );
        splitStartDist = targetTotalDist;
        splitStartTime = interpTime;
        splitStartAlt = interpAlt;
      }
    }

    final remainingDist = accumulatedDist - splitStartDist;
    if (remainingDist >= 30) {
      final last = points.last;
      final splitSec =
          last.timestamp.difference(splitStartTime).inSeconds.clamp(1, 86400);
      final pacePerKm = splitSec / (remainingDist / 1000.0);
      splits.add(
        RunSplit(
          splitNumber: splitIndex,
          distanceMeters: remainingDist,
          durationSeconds: splitSec,
          paceSecondsPerKm: pacePerKm,
          elevationDiffMeters: last.altitude - splitStartAlt,
        ),
      );
    }

    return splits;
  }

  /// Generates a friendly default run title based on the time of day.
  static String defaultTitleForTime(DateTime dt) {
    final h = dt.hour;
    if (h < 5) return 'Night Run';
    if (h < 12) return 'Morning Run';
    if (h < 17) return 'Afternoon Run';
    if (h < 21) return 'Evening Run';
    return 'Night Run';
  }
}
