import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/run_record.dart';
import '../providers/profile_provider.dart';
import '../providers/runs_provider.dart';
import '../services/unit_formatter.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/enma_card.dart';
import '../widgets/route_map_view.dart';
import '../widgets/stat_tile.dart';
import 'run_camera_screen.dart';

/// Full detail screen for a saved run: interactive map, stats, per-km/mi splits, Delete, and Add photo.
class RunDetailScreen extends ConsumerWidget {
  const RunDetailScreen({super.key, required this.run});

  final RunRecord run;

  Future<void> _deleteRun(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: EnmaColors.background,
        title: Text('Delete run?', style: EnmaTypography.headingMedium()),
        content: Text(
          'This will permanently remove "${run.title}" from your history.',
          style: EnmaTypography.bodySecondary(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: EnmaColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && run.id != null) {
      HapticFeedback.mediumImpact();
      await ref.read(runsProvider.notifier).deleteRun(run.id!);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _openAddPhoto(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RunCameraScreen(run: run),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final useMiles = ref.watch(profileProvider).useMiles;
    final splitSize = useMiles ? UnitFormatter.metersPerMile : 1000.0;
    final splits = run.computeSplits(splitSizeMeters: splitSize);
    final dateText = DateFormat('EEEE, MMM d, yyyy • h:mm a').format(
      run.startedAt,
    );

    final fastestPace = splits.isEmpty
        ? 0.0
        : splits
            .map((s) => s.paceSecondsPerKm)
            .where((p) => p > 0)
            .fold<double>(double.infinity, (a, b) => a < b ? a : b);
    final slowestPace = splits.isEmpty
        ? 0.0
        : splits
            .map((s) => s.paceSecondsPerKm)
            .where((p) => p > 0)
            .fold<double>(0.0, (a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: EnmaColors.background,
      appBar: AppBar(
        title: Text(run.title),
        actions: [
          IconButton(
            tooltip: 'Delete run',
            onPressed: () => _deleteRun(context, ref),
            icon: const Icon(Icons.delete_outline_rounded,
                color: EnmaColors.danger),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text(dateText, style: EnmaTypography.bodySecondary(fontSize: 13)),
            const SizedBox(height: 12),
            RouteMapView(points: run.points, height: 250),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  _openAddPhoto(context);
                },
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Add photo'),
              ),
            ),
            const SizedBox(height: 14),
            EnmaCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'DISTANCE',
                          value: UnitFormatter.formatDistance(
                            run.distanceMeters,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.distanceUnit(useMiles: useMiles),
                          valueFontSize: 32,
                          valueColor: EnmaColors.accent,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'TIME',
                          value: UnitFormatter.formatDuration(
                            run.durationSeconds,
                          ),
                          valueFontSize: 32,
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'AVG PACE',
                          value: UnitFormatter.formatPace(
                            run.avgPaceSecondsPerKm,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.paceUnit(useMiles: useMiles),
                          valueFontSize: 24,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'ELEV GAIN',
                          value: UnitFormatter.formatElevation(
                            run.elevationGainMeters,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.elevationUnit(useMiles: useMiles),
                          valueFontSize: 24,
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'MAX ELEV',
                          value: UnitFormatter.formatElevation(
                            run.maxElevationMeters,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.elevationUnit(useMiles: useMiles),
                          valueFontSize: 20,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'STEPS',
                          value: '${run.steps}',
                          valueFontSize: 20,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'CALORIES',
                          value: '${run.calories}',
                          unit: 'kcal',
                          valueFontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            EnmaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SPLITS (${useMiles ? 'PER MILE' : 'PER KM'})',
                    style: EnmaTypography.statLabel(),
                  ),
                  const SizedBox(height: 12),
                  if (splits.isEmpty)
                    Text(
                      'Not enough GPS distance for splits.',
                      style: EnmaTypography.bodySecondary(fontSize: 13),
                    )
                  else ...[
                    Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(
                            useMiles ? 'MI' : 'KM',
                            style: EnmaTypography.statLabel()
                                .copyWith(fontSize: 10),
                          ),
                        ),
                        SizedBox(
                          width: 72,
                          child: Text(
                            'PACE',
                            style: EnmaTypography.statLabel()
                                .copyWith(fontSize: 10),
                          ),
                        ),
                        const Expanded(child: SizedBox()),
                        Text(
                          'ELEV',
                          style: EnmaTypography.statLabel()
                              .copyWith(fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...splits.map((s) {
                      final span = (slowestPace - fastestPace).abs();
                      final ratio = span > 1
                          ? 1.0 -
                              ((s.paceSecondsPerKm - fastestPace) / span)
                                  .clamp(0.0, 0.7)
                          : 0.85;
                      final elevSign = s.elevationDiffMeters >= 0 ? '+' : '';
                      final elevVal = UnitFormatter.formatElevation(
                        s.elevationDiffMeters,
                        useMiles: useMiles,
                      );
                      final elevUnit =
                          UnitFormatter.elevationUnit(useMiles: useMiles);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              child: Text(
                                '${s.splitNumber}',
                                style: EnmaTypography.body(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 72,
                              child: Text(
                                UnitFormatter.formatPace(
                                  s.paceSecondsPerKm,
                                  useMiles: useMiles,
                                ),
                                style: EnmaTypography.body(
                                  fontWeight: FontWeight.w700,
                                  color: EnmaColors.textPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: ratio.clamp(0.25, 1.0),
                                  minHeight: 8,
                                  backgroundColor: EnmaColors.surfaceSubtle,
                                  valueColor: const AlwaysStoppedAnimation(
                                    EnmaColors.accent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 52,
                              child: Text(
                                '$elevSign$elevVal$elevUnit',
                                textAlign: TextAlign.right,
                                style: EnmaTypography.bodySecondary(
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _deleteRun(context, ref),
                style: OutlinedButton.styleFrom(
                  foregroundColor: EnmaColors.danger,
                  side: const BorderSide(color: EnmaColors.border),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete run'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
