import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/enma_tab.dart';
import '../models/run_record.dart';
import '../providers/navigation_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/runs_provider.dart';
import '../services/unit_formatter.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/enma_card.dart';
import '../widgets/route_mini_preview.dart';
import '../widgets/stat_tile.dart';
import 'run_detail_screen.dart';

/// Scrollable history of saved runs with mini route previews and debug sample seeding.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _seedSamples(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final weightKg = ref.read(profileProvider).weightKg;
    final count = await ref
        .read(runsProvider.notifier)
        .seedSampleRuns(weightKg: weightKg);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Added $count sample runs for testing.')),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runsAsync = ref.watch(runsProvider);
    final useMiles = ref.watch(profileProvider).useMiles;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('History', style: EnmaTypography.headingLarge()),
                if (kDebugMode)
                  TextButton.icon(
                    onPressed: () => _seedSamples(context, ref),
                    style: TextButton.styleFrom(
                      foregroundColor: EnmaColors.accent,
                      backgroundColor: EnmaColors.accentSoft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.science_rounded, size: 16),
                    label: Text(
                      'Seed runs',
                      style: EnmaTypography.body(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: EnmaColors.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: runsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: EnmaColors.accent),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 40,
                        color: EnmaColors.danger,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Could not load run history',
                        style: EnmaTypography.headingSmall(),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$err',
                        style: EnmaTypography.bodySecondary(),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              data: (runs) {
                if (runs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: const BoxDecoration(
                              color: EnmaColors.accentSoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.directions_run_rounded,
                              color: EnmaColors.accent,
                              size: 36,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No runs yet. Go for your first run',
                            style: EnmaTypography.headingMedium(),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your recorded GPS routes, splits, and share cards will appear here.',
                            style: EnmaTypography.bodySecondary(),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(navigationProvider.notifier)
                                  .selectTab(EnmaTab.record);
                            },
                            child: const Text('Go to Record'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: runs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final run = runs[index];
                    return _RunHistoryCard(
                      run: run,
                      useMiles: useMiles,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RunDetailScreen(run: run),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RunHistoryCard extends StatelessWidget {
  const _RunHistoryCard({
    required this.run,
    required this.useMiles,
    required this.onTap,
  });

  final RunRecord run;
  final bool useMiles;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('EEE, MMM d • h:mm a').format(run.startedAt);

    return EnmaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateText,
                      style: EnmaTypography.bodySecondary(fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      run.title,
                      style: EnmaTypography.headingMedium(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 84,
                height: 62,
                child: RouteMiniPreview(
                  points: run.points,
                  strokeWidth: 3.0,
                  padding: 8,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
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
                  valueFontSize: 22,
                  valueColor: EnmaColors.accent,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: 'AVG PACE',
                  value: UnitFormatter.formatPace(
                    run.avgPaceSecondsPerKm,
                    useMiles: useMiles,
                  ),
                  unit: UnitFormatter.paceUnit(useMiles: useMiles),
                  valueFontSize: 22,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: 'TIME',
                  value: UnitFormatter.formatDuration(run.durationSeconds),
                  valueFontSize: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
