import 'package:latlong2/latlong.dart';

/// A single GPS sample recorded during a run.
class RoutePoint {
  const RoutePoint({
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.accuracy,
    required this.speed,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double altitude;
  final double accuracy;
  final double speed;
  final DateTime timestamp;

  LatLng toLatLng() => LatLng(latitude, longitude);

  Map<String, Object?> toDbMap(int runId, int seq) => {
        'run_id': runId,
        'seq': seq,
        'latitude': latitude,
        'longitude': longitude,
        'altitude': altitude,
        'accuracy': accuracy,
        'speed': speed,
        'timestamp_ms': timestamp.millisecondsSinceEpoch,
      };

  factory RoutePoint.fromDbMap(Map<String, Object?> map) => RoutePoint(
        latitude: (map['latitude'] as num).toDouble(),
        longitude: (map['longitude'] as num).toDouble(),
        altitude: (map['altitude'] as num).toDouble(),
        accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0,
        speed: (map['speed'] as num?)?.toDouble() ?? 0,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (map['timestamp_ms'] as num).toInt(),
        ),
      );

  Map<String, dynamic> toJson() => {
        'lat': latitude,
        'lng': longitude,
        'alt': altitude,
        'acc': accuracy,
        'spd': speed,
        'ts': timestamp.toIso8601String(),
      };

  factory RoutePoint.fromJson(Map<String, dynamic> json) => RoutePoint(
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lng'] as num).toDouble(),
        altitude: (json['alt'] as num?)?.toDouble() ?? 0,
        accuracy: (json['acc'] as num?)?.toDouble() ?? 0,
        speed: (json['spd'] as num?)?.toDouble() ?? 0,
        timestamp: DateTime.parse(json['ts'] as String),
      );
}
