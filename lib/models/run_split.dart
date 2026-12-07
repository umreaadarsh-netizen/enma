/// Pace and elevation summary for one split (per km or per mile).
class RunSplit {
  const RunSplit({
    required this.splitNumber,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.paceSecondsPerKm,
    required this.elevationDiffMeters,
  });

  final int splitNumber;
  final double distanceMeters;
  final int durationSeconds;
  final double paceSecondsPerKm;
  final double elevationDiffMeters;
}
