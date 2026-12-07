import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/enma_database.dart';
import '../models/run_record.dart';
import '../services/sample_runs_seed.dart';

/// Holds all persisted runs from SQLite and exposes mutations.
class RunsNotifier extends AsyncNotifier<List<RunRecord>> {
  @override
  Future<List<RunRecord>> build() async {
    return EnmaDatabase.instance.getAllRuns();
  }

  /// Saves a run and returns whether it broke any existing Personal Record.
  Future<({RunRecord saved, List<String> brokenPrs})> saveRun(
    RunRecord run,
  ) async {
    final existing = state.value ?? await EnmaDatabase.instance.getAllRuns();
    final brokenPrs = _detectBrokenPrs(run, existing);

    final saved = await EnmaDatabase.instance.insertRun(run);
    final updated = [saved, ...existing]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    state = AsyncData(updated);
    return (saved: saved, brokenPrs: brokenPrs);
  }

  Future<void> deleteRun(int runId) async {
    await EnmaDatabase.instance.deleteRun(runId);
    final current = state.value ?? const <RunRecord>[];
    state = AsyncData(current.where((r) => r.id != runId).toList());
  }

  Future<void> attachPhoto(int runId, String photoPath) async {
    await EnmaDatabase.instance.updateRunPhotoPath(runId, photoPath);
    final current = state.value ?? const <RunRecord>[];
    state = AsyncData(
      current
          .map((r) => r.id == runId ? r.copyWith(photoPath: photoPath) : r)
          .toList(),
    );
  }

  Future<int> importRuns(List<RunRecord> runs) async {
    final inserted = <RunRecord>[];
    for (final run in runs) {
      inserted.add(await EnmaDatabase.instance.insertRun(run));
    }
    final refreshed = await EnmaDatabase.instance.getAllRuns();
    state = AsyncData(refreshed);
    return inserted.length;
  }

  Future<int> seedSampleRuns({double weightKg = 70.0}) async {
    final samples = SampleRunsSeed.buildSampleRuns(weightKg: weightKg);
    for (final sample in samples) {
      await EnmaDatabase.instance.insertRun(sample);
    }
    final refreshed = await EnmaDatabase.instance.getAllRuns();
    state = AsyncData(refreshed);
    return samples.length;
  }

  List<String> _detectBrokenPrs(RunRecord candidate, List<RunRecord> previous) {
    if (candidate.distanceMeters < 200 || candidate.durationSeconds < 30) {
      return const [];
    }
    final broken = <String>[];

    final prevLongest = previous.fold<double>(
      0,
      (maxVal, r) => r.distanceMeters > maxVal ? r.distanceMeters : maxVal,
    );
    if (candidate.distanceMeters > prevLongest) {
      broken.add('Longest Run');
    }

    final prevBestPace = previous
        .where((r) => r.distanceMeters >= 500 && r.avgPaceSecondsPerKm > 0)
        .fold<double>(
          double.infinity,
          (best, r) =>
              r.avgPaceSecondsPerKm < best ? r.avgPaceSecondsPerKm : best,
        );
    if (candidate.distanceMeters >= 500 &&
        candidate.avgPaceSecondsPerKm > 0 &&
        candidate.avgPaceSecondsPerKm < prevBestPace) {
      broken.add('Best Pace');
    }

    for (final milestone in const [
      (meters: 1000.0, label: 'Fastest 1K'),
      (meters: 5000.0, label: 'Fastest 5K'),
      (meters: 10000.0, label: 'Fastest 10K'),
    ]) {
      if (candidate.distanceMeters >= milestone.meters &&
          candidate.avgPaceSecondsPerKm > 0) {
        final candTime =
            candidate.avgPaceSecondsPerKm * (milestone.meters / 1000.0);
        final prevBest = previous
            .where((r) =>
                r.distanceMeters >= milestone.meters &&
                r.avgPaceSecondsPerKm > 0)
            .fold<double>(
              double.infinity,
              (best, r) {
                final t = r.avgPaceSecondsPerKm * (milestone.meters / 1000.0);
                return t < best ? t : best;
              },
            );
        if (candTime < prevBest) {
          broken.add(milestone.label);
        }
      }
    }

    return broken;
  }
}

final runsProvider = AsyncNotifierProvider<RunsNotifier, List<RunRecord>>(
  RunsNotifier.new,
);
