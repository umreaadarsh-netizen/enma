/// Formats distances, paces, durations, elevations, and calories for km or miles.
abstract final class UnitFormatter {
  static const double metersPerMile = 1609.344;
  static const double metersToFeet = 3.28084;

  static String distanceUnit({required bool useMiles}) =>
      useMiles ? 'mi' : 'km';

  static String paceUnit({required bool useMiles}) =>
      useMiles ? '/mi' : '/km';

  static String elevationUnit({required bool useMiles}) =>
      useMiles ? 'ft' : 'm';

  static double distanceValue(double meters, {required bool useMiles}) =>
      useMiles ? meters / metersPerMile : meters / 1000.0;

  static String formatDistance(double meters, {required bool useMiles}) {
    return distanceValue(meters, useMiles: useMiles).toStringAsFixed(2);
  }

  static String formatDistanceWithUnit(
    double meters, {
    required bool useMiles,
  }) {
    return '${formatDistance(meters, useMiles: useMiles)} ${distanceUnit(useMiles: useMiles)}';
  }

  /// Formats pace given seconds per kilometer, converting to min/mi if [useMiles] is true.
  static String formatPace(double secondsPerKm, {required bool useMiles}) {
    if (secondsPerKm.isNaN ||
        secondsPerKm.isInfinite ||
        secondsPerKm <= 0 ||
        secondsPerKm > 3600) {
      return '--:--';
    }
    final adjusted = useMiles ? secondsPerKm * 1.609344 : secondsPerKm;
    final totalSeconds = adjusted.round();
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  static String formatDuration(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = clamped ~/ 3600;
    final minutes = (clamped % 3600) ~/ 60;
    final seconds = clamped % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  static String formatElevation(double meters, {required bool useMiles}) {
    final val = useMiles ? meters * metersToFeet : meters;
    return val.round().toString();
  }

  /// Estimates calories burned from weight (kg) and distance (meters) using ~1.036 kcal/kg/km.
  static int estimateCalories({
    required double distanceMeters,
    required double weightKg,
  }) {
    final km = distanceMeters / 1000.0;
    return (km * weightKg * 1.036).round();
  }
}
