import 'package:flutter_test/flutter_test.dart';

import 'package:enma/models/route_point.dart';
import 'package:enma/models/run_record.dart';
import 'package:enma/services/elevation_smoother.dart';
import 'package:enma/services/stats_calculator.dart';
import 'package:enma/services/unit_formatter.dart';

void main() {
  test('UnitFormatter converts km and miles accurately', () {
    expect(UnitFormatter.formatDistance(5000, useMiles: false), '5.00');
    expect(UnitFormatter.formatDistance(1609.344, useMiles: true), '1.00');
    expect(UnitFormatter.formatPace(300, useMiles: false), '5:00');
    expect(UnitFormatter.formatDuration(3661), '1:01:01');
    expect(UnitFormatter.estimateCalories(distanceMeters: 10000, weightKg: 70),
        725);
  });

  test('ElevationSmoother filters micro-jitter and tracks max elevation', () {
    final smoother = ElevationSmoother(windowSize: 3, gainThresholdMeters: 2.0);
    smoother.addSample(100.0);
    smoother.addSample(100.4);
    smoother.addSample(99.8);
    expect(smoother.totalGainMeters, 0.0);

    smoother.addSample(104.0);
    smoother.addSample(106.0);
    smoother.addSample(108.0);
    expect(smoother.totalGainMeters, greaterThan(4.0));
    expect(smoother.maxElevationMeters, closeTo(106.0, 0.1));
  });

  test('StatsCalculator computes weekly totals, streak, and PRs', () {
    final now = DateTime(2026, 12, 6, 9, 0); // Sunday
    final runs = [
      RunRecord(
        id: 1,
        title: 'Sunday 5K',
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 25)),
        distanceMeters: 5000,
        durationSeconds: 1500,
        avgPaceSecondsPerKm: 300,
        elevationGainMeters: 40,
        maxElevationMeters: 80,
        steps: 6200,
        calories: 360,
        points: const <RoutePoint>[],
      ),
      RunRecord(
        id: 2,
        title: 'Saturday 2K',
        startedAt: now.subtract(const Duration(days: 1)),
        endedAt: now
            .subtract(const Duration(days: 1))
            .add(const Duration(minutes: 11)),
        distanceMeters: 2000,
        durationSeconds: 660,
        avgPaceSecondsPerKm: 330,
        elevationGainMeters: 15,
        maxElevationMeters: 50,
        steps: 2500,
        calories: 145,
        points: const <RoutePoint>[],
      ),
    ];

    final weekly = StatsCalculator.weeklyStats(runs, now: now);
    expect(weekly.runCount, 2);
    expect(weekly.totalDistanceMeters, 7000);
    expect(StatsCalculator.currentDayStreak(runs, now: now), 2);

    final prs = StatsCalculator.computePersonalRecords(runs);
    expect(prs.longestDistanceMeters, 5000);
    expect(prs.longestIsNew, isTrue);
    expect(prs.fastest5kSec, 1500);
    expect(prs.fastest1kSec, 300);
  });
}
