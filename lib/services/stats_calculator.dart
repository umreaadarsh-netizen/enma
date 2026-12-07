import 'package:geolocator/geolocator.dart';

import '../models/run_record.dart';

class PeriodStats {
  const PeriodStats({
    required this.totalDistanceMeters,
    required this.totalDurationSeconds,
    required this.runCount,
    required this.bars,
  });

  final double totalDistanceMeters;
  final int totalDurationSeconds;
  final int runCount;
  final List<ChartBarBucket> bars;
}

class ChartBarBucket {
  const ChartBarBucket({
    required this.label,
    required this.distanceMeters,
  });

  final String label;
  final double distanceMeters;
}

class PersonalRecords {
  const PersonalRecords({
    this.fastest1kSec,
    this.fastest1kIsNew = false,
    this.fastest5kSec,
    this.fastest5kIsNew = false,
    this.fastest10kSec,
    this.fastest10kIsNew = false,
    this.longestDistanceMeters = 0,
    this.longestIsNew = false,
    this.bestPaceSecPerKm,
    this.bestPaceIsNew = false,
  });

  final int? fastest1kSec;
  final bool fastest1kIsNew;
  final int? fastest5kSec;
  final bool fastest5kIsNew;
  final int? fastest10kSec;
  final bool fastest10kIsNew;
  final double longestDistanceMeters;
  final bool longestIsNew;
  final double? bestPaceSecPerKm;
  final bool bestPaceIsNew;
}

/// Computes weekly/monthly aggregates, streaks, and personal records from saved runs.
abstract final class StatsCalculator {
  static PeriodStats weeklyStats(List<RunRecord> runs, {DateTime? now}) {
    final refDate = now ?? DateTime.now();
    final today = DateTime(refDate.year, refDate.month, refDate.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final nextMonday = monday.add(const Duration(days: 7));

    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final buckets = List<double>.filled(7, 0.0);
    var totalDist = 0.0;
    var totalDur = 0;
    var count = 0;

    for (final run in runs) {
      if (!run.startedAt.isBefore(monday) &&
          run.startedAt.isBefore(nextMonday)) {
        final dayIdx =
            DateTime(run.startedAt.year, run.startedAt.month, run.startedAt.day)
                .difference(monday)
                .inDays;
        if (dayIdx >= 0 && dayIdx < 7) {
          buckets[dayIdx] += run.distanceMeters;
        }
        totalDist += run.distanceMeters;
        totalDur += run.durationSeconds;
        count++;
      }
    }

    return PeriodStats(
      totalDistanceMeters: totalDist,
      totalDurationSeconds: totalDur,
      runCount: count,
      bars: List.generate(
        7,
        (i) => ChartBarBucket(label: dayLabels[i], distanceMeters: buckets[i]),
      ),
    );
  }

  static PeriodStats monthlyStats(List<RunRecord> runs, {DateTime? now}) {
    final refDate = now ?? DateTime.now();
    final monthStart = DateTime(refDate.year, refDate.month, 1);
    final nextMonthStart = DateTime(refDate.year, refDate.month + 1, 1);
    final daysInMonth = nextMonthStart.difference(monthStart).inDays;
    final weekCount = ((daysInMonth - 1) ~/ 7) + 1;

    final buckets = List<double>.filled(weekCount, 0.0);
    var totalDist = 0.0;
    var totalDur = 0;
    var count = 0;

    for (final run in runs) {
      if (!run.startedAt.isBefore(monthStart) &&
          run.startedAt.isBefore(nextMonthStart)) {
        final weekIdx = (run.startedAt.day - 1) ~/ 7;
        if (weekIdx >= 0 && weekIdx < weekCount) {
          buckets[weekIdx] += run.distanceMeters;
        }
        totalDist += run.distanceMeters;
        totalDur += run.durationSeconds;
        count++;
      }
    }

    return PeriodStats(
      totalDistanceMeters: totalDist,
      totalDurationSeconds: totalDur,
      runCount: count,
      bars: List.generate(
        weekCount,
        (i) => ChartBarBucket(label: 'W${i + 1}', distanceMeters: buckets[i]),
      ),
    );
  }

  /// Counts consecutive calendar days with at least one run ending today or yesterday.
  static int currentDayStreak(List<RunRecord> runs, {DateTime? now}) {
    if (runs.isEmpty) return 0;
    final refDate = now ?? DateTime.now();
    final today = DateTime(refDate.year, refDate.month, refDate.day);

    final runDays = runs
        .map((r) => DateTime(r.startedAt.year, r.startedAt.month, r.startedAt.day))
        .toSet();

    var cursor = today;
    if (!runDays.contains(cursor)) {
      cursor = today.subtract(const Duration(days: 1));
      if (!runDays.contains(cursor)) return 0;
    }

    var streak = 0;
    while (runDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static PersonalRecords computePersonalRecords(List<RunRecord> runs) {
    if (runs.isEmpty) return const PersonalRecords();

    final sorted = [...runs]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final latestRunId = sorted.first.id;

    int? best1k;
    int? best1kRunId;
    int? best5k;
    int? best5kRunId;
    int? best10k;
    int? best10kRunId;
    var longest = 0.0;
    int? longestRunId;
    double? bestPace;
    int? bestPaceRunId;

    for (final run in sorted) {
      if (run.distanceMeters > longest) {
        longest = run.distanceMeters;
        longestRunId = run.id;
      }

      if (run.distanceMeters >= 500 && run.avgPaceSecondsPerKm > 0) {
        if (bestPace == null || run.avgPaceSecondsPerKm < bestPace) {
          bestPace = run.avgPaceSecondsPerKm;
          bestPaceRunId = run.id;
        }
      }

      final t1k = _bestSegmentTimeSeconds(run, 1000.0);
      if (t1k != null && (best1k == null || t1k < best1k)) {
        best1k = t1k;
        best1kRunId = run.id;
      }

      final t5k = _bestSegmentTimeSeconds(run, 5000.0);
      if (t5k != null && (best5k == null || t5k < best5k)) {
        best5k = t5k;
        best5kRunId = run.id;
      }

      final t10k = _bestSegmentTimeSeconds(run, 10000.0);
      if (t10k != null && (best10k == null || t10k < best10k)) {
        best10k = t10k;
        best10kRunId = run.id;
      }
    }

    final hasMultipleRuns = runs.length > 1;
    return PersonalRecords(
      fastest1kSec: best1k,
      fastest1kIsNew:
          best1kRunId != null && best1kRunId == latestRunId && hasMultipleRuns,
      fastest5kSec: best5k,
      fastest5kIsNew:
          best5kRunId != null && best5kRunId == latestRunId && hasMultipleRuns,
      fastest10kSec: best10k,
      fastest10kIsNew:
          best10kRunId != null && best10kRunId == latestRunId && hasMultipleRuns,
      longestDistanceMeters: longest,
      longestIsNew:
          longestRunId != null && longestRunId == latestRunId && hasMultipleRuns,
      bestPaceSecPerKm: bestPace,
      bestPaceIsNew: bestPaceRunId != null &&
          bestPaceRunId == latestRunId &&
          hasMultipleRuns,
    );
  }

  static int? _bestSegmentTimeSeconds(RunRecord run, double targetMeters) {
    if (run.distanceMeters < targetMeters || run.durationSeconds <= 0) {
      return null;
    }

    final pts = run.points;
    if (pts.length >= 2) {
      final cumDist = <double>[0.0];
      for (var i = 1; i < pts.length; i++) {
        cumDist.add(
          cumDist.last +
              Geolocator.distanceBetween(
                pts[i - 1].latitude,
                pts[i - 1].longitude,
                pts[i].latitude,
                pts[i].longitude,
              ),
        );
      }

      if (cumDist.last >= targetMeters) {
        var left = 0;
        var bestSec = double.infinity;
        for (var right = 1; right < pts.length; right++) {
          while (left < right - 1 &&
              cumDist[right] - cumDist[left + 1] >= targetMeters) {
            left++;
          }
          final spanDist = cumDist[right] - cumDist[left];
          if (spanDist >= targetMeters) {
            final spanSec =
                pts[right].timestamp.difference(pts[left].timestamp).inSeconds;
            if (spanSec > 0) {
              final scaled = spanSec * (targetMeters / spanDist);
              if (scaled < bestSec) bestSec = scaled;
            }
          }
        }
        if (bestSec.isFinite) return bestSec.round();
      }
    }

    if (run.avgPaceSecondsPerKm > 0) {
      return (run.avgPaceSecondsPerKm * (targetMeters / 1000.0)).round();
    }
    return null;
  }
}
