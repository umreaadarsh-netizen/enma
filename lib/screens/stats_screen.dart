import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/run_record.dart';
import '../providers/profile_provider.dart';
import '../providers/runs_provider.dart';
import '../services/stats_calculator.dart';
import '../services/unit_formatter.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/enma_card.dart';
import '../widgets/goal_progress_ring.dart';
import '../widgets/pr_badge.dart';
import '../widgets/stat_tile.dart';

enum _StatsPeriod { weekly, monthly }

/// Stats tab: weekly/monthly totals + orange bar chart, editable goal ring,
/// streak flame counter, and personal records with "New PR" badges.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  _StatsPeriod _period = _StatsPeriod.weekly;

  Future<void> _editGoalDialog(double currentGoalKm, bool useMiles) async {
    final displayGoal = useMiles
        ? (currentGoalKm * 1000.0 / UnitFormatter.metersPerMile)
        : currentGoalKm;
    final controller = TextEditingController(
      text: displayGoal.toStringAsFixed(1),
    );
    final unit = UnitFormatter.distanceUnit(useMiles: useMiles);

    final nextGoalKm = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: EnmaColors.background,
        title: Text('Weekly Distance Goal',
            style: EnmaTypography.headingMedium()),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Target ($unit)',
            hintText: useMiles ? '15.0' : '25.0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = double.tryParse(controller.text.trim());
              if (parsed == null || parsed <= 0 || parsed > 500) {
                Navigator.of(ctx).pop();
                return;
              }
              final km = useMiles
                  ? (parsed * UnitFormatter.metersPerMile / 1000.0)
                  : parsed;
              Navigator.of(ctx).pop(km);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (nextGoalKm != null) {
      HapticFeedback.selectionClick();
      await ref
          .read(profileProvider.notifier)
          .updateProfile(weeklyGoalKm: nextGoalKm);
    }
  }

  @override
  Widget build(BuildContext context) {
    final runsAsync = ref.watch(runsProvider);
    final profile = ref.watch(profileProvider);
    final useMiles = profile.useMiles;

    return SafeArea(
      child: runsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: EnmaColors.accent),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load stats: $err',
              style: EnmaTypography.bodySecondary(),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (runs) => _buildContent(
          context,
          runs: runs,
          weeklyGoalKm: profile.weeklyGoalKm,
          useMiles: useMiles,
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required List<RunRecord> runs,
    required double weeklyGoalKm,
    required bool useMiles,
  }) {
    final weekly = StatsCalculator.weeklyStats(runs);
    final monthly = StatsCalculator.monthlyStats(runs);
    final activePeriod =
        _period == _StatsPeriod.weekly ? weekly : monthly;
    final streakDays = StatsCalculator.currentDayStreak(runs);
    final prs = StatsCalculator.computePersonalRecords(runs);

    final goalMeters = weeklyGoalKm * 1000.0;
    final goalProgress =
        goalMeters > 0 ? (weekly.totalDistanceMeters / goalMeters) : 0.0;
    final remainingMeters =
        math.max(0.0, goalMeters - weekly.totalDistanceMeters);
    final unit = UnitFormatter.distanceUnit(useMiles: useMiles);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Stats', style: EnmaTypography.headingLarge()),
            _StreakBadge(streakDays: streakDays),
          ],
        ),
        if (runs.isEmpty) ...[
          const SizedBox(height: 12),
          EnmaCard(
            backgroundColor: EnmaColors.surfaceSubtle,
            child: Row(
              children: [
                const Icon(
                  Icons.insights_rounded,
                  color: EnmaColors.accent,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No runs logged yet. Complete your first run to unlock personal records and streaks.',
                    style: EnmaTypography.bodySecondary(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Weekly distance goal ring card
        EnmaCard(
          onTap: () => _editGoalDialog(weeklyGoalKm, useMiles),
          child: Row(
            children: [
              GoalProgressRing(progress: goalProgress),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'WEEKLY GOAL',
                          style: EnmaTypography.statLabel(),
                        ),
                        Text(
                          'Edit',
                          style: EnmaTypography.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: EnmaColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${UnitFormatter.formatDistance(weekly.totalDistanceMeters, useMiles: useMiles)} / ${UnitFormatter.formatDistance(goalMeters, useMiles: useMiles)} $unit',
                      style: EnmaTypography.statValue(fontSize: 24),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      remainingMeters <= 10
                          ? 'Weekly goal reached!'
                          : '${UnitFormatter.formatDistance(remainingMeters, useMiles: useMiles)} $unit to go',
                      style: EnmaTypography.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: remainingMeters <= 10
                            ? EnmaColors.success
                            : EnmaColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Weekly / Monthly totals & orange bar chart
        EnmaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _period == _StatsPeriod.weekly
                        ? 'THIS WEEK'
                        : 'THIS MONTH',
                    style: EnmaTypography.statLabel(),
                  ),
                  SegmentedButton<_StatsPeriod>(
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: WidgetStateProperty.resolveWith((s) {
                        if (s.contains(WidgetState.selected)) {
                          return EnmaColors.accent;
                        }
                        return EnmaColors.surfaceSubtle;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((s) {
                        if (s.contains(WidgetState.selected)) {
                          return Colors.white;
                        }
                        return EnmaColors.textSecondary;
                      }),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: _StatsPeriod.weekly,
                        label: Text('Week'),
                      ),
                      ButtonSegment(
                        value: _StatsPeriod.monthly,
                        label: Text('Month'),
                      ),
                    ],
                    selected: {_period},
                    onSelectionChanged: (sel) {
                      HapticFeedback.selectionClick();
                      setState(() => _period = sel.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'DISTANCE',
                      value: UnitFormatter.formatDistance(
                        activePeriod.totalDistanceMeters,
                        useMiles: useMiles,
                      ),
                      unit: unit,
                      valueFontSize: 24,
                      valueColor: EnmaColors.accent,
                    ),
                  ),
                  Expanded(
                    child: StatTile(
                      label: 'TIME',
                      value: UnitFormatter.formatDuration(
                        activePeriod.totalDurationSeconds,
                      ),
                      valueFontSize: 24,
                    ),
                  ),
                  Expanded(
                    child: StatTile(
                      label: 'RUNS',
                      value: '${activePeriod.runCount}',
                      valueFontSize: 24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 170,
                child: _OrangeBarChart(
                  bars: activePeriod.bars,
                  useMiles: useMiles,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Personal Records
        EnmaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PERSONAL RECORDS', style: EnmaTypography.statLabel()),
              const SizedBox(height: 12),
              _PrRow(
                title: 'Fastest 1 km',
                value: prs.fastest1kSec != null
                    ? UnitFormatter.formatDuration(prs.fastest1kSec!)
                    : '--:--',
                isNew: prs.fastest1kIsNew,
              ),
              const Divider(height: 18),
              _PrRow(
                title: 'Fastest 5 km',
                value: prs.fastest5kSec != null
                    ? UnitFormatter.formatDuration(prs.fastest5kSec!)
                    : '--:--',
                isNew: prs.fastest5kIsNew,
              ),
              const Divider(height: 18),
              _PrRow(
                title: 'Fastest 10 km',
                value: prs.fastest10kSec != null
                    ? UnitFormatter.formatDuration(prs.fastest10kSec!)
                    : '--:--',
                isNew: prs.fastest10kIsNew,
              ),
              const Divider(height: 18),
              _PrRow(
                title: 'Longest run',
                value: prs.longestDistanceMeters > 0
                    ? UnitFormatter.formatDistanceWithUnit(
                        prs.longestDistanceMeters,
                        useMiles: useMiles,
                      )
                    : '0.00 $unit',
                isNew: prs.longestIsNew,
              ),
              const Divider(height: 18),
              _PrRow(
                title: 'Best pace',
                value: prs.bestPaceSecPerKm != null
                    ? '${UnitFormatter.formatPace(prs.bestPaceSecPerKm!, useMiles: useMiles)} ${UnitFormatter.paceUnit(useMiles: useMiles)}'
                    : '--:--',
                isNew: prs.bestPaceIsNew,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streakDays});

  final int streakDays;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: EnmaColors.accentSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: EnmaColors.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: EnmaColors.accent,
            size: 18,
          ),
          const SizedBox(width: 5),
          Text(
            '$streakDays day${streakDays == 1 ? '' : 's'} streak',
            style: EnmaTypography.body(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: EnmaColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrRow extends StatelessWidget {
  const _PrRow({
    required this.title,
    required this.value,
    required this.isNew,
  });

  final String title;
  final String value;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: EnmaTypography.body(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (isNew) ...[
          const PrBadge(label: 'New PR'),
          const SizedBox(width: 10),
        ],
        Text(
          value,
          style: EnmaTypography.statValue(fontSize: 20),
        ),
      ],
    );
  }
}

class _OrangeBarChart extends StatelessWidget {
  const _OrangeBarChart({
    required this.bars,
    required this.useMiles,
  });

  final List<ChartBarBucket> bars;
  final bool useMiles;

  @override
  Widget build(BuildContext context) {
    final values = bars
        .map(
          (b) => UnitFormatter.distanceValue(
            b.distanceMeters,
            useMiles: useMiles,
          ),
        )
        .toList();
    final maxVal = values.fold<double>(0.0, (m, v) => v > m ? v : m);
    final chartMaxY = math.max(5.0, (maxVal * 1.25).ceilToDouble());

    return BarChart(
      BarChartData(
        maxY: chartMaxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: chartMaxY / 4,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: EnmaColors.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => EnmaColors.textPrimary,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final unit = UnitFormatter.distanceUnit(useMiles: useMiles);
              return BarTooltipItem(
                '${rod.toY.toStringAsFixed(2)} $unit',
                EnmaTypography.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: chartMaxY / 2,
              getTitlesWidget: (val, meta) => Text(
                val.toStringAsFixed(0),
                style: EnmaTypography.bodySecondary(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= bars.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    bars[idx].label,
                    style: EnmaTypography.bodySecondary(fontSize: 11).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(bars.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                color: EnmaColors.accent,
                width: 18,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: chartMaxY,
                  color: EnmaColors.surfaceSubtle,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
