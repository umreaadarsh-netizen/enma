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
import '../widgets/pr_badge.dart';
import '../widgets/route_map_view.dart';
import '../widgets/stat_tile.dart';
import 'run_camera_screen.dart';

/// Post-run summary screen shown after holding Stop, with Save and Discard actions.
class RunSummaryScreen extends ConsumerStatefulWidget {
  const RunSummaryScreen({super.key, required this.run});

  final RunRecord run;

  @override
  ConsumerState<RunSummaryScreen> createState() => _RunSummaryScreenState();
}

class _RunSummaryScreenState extends ConsumerState<RunSummaryScreen> {
  late final TextEditingController _titleController;
  late RunRecord _draftRun;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _draftRun = widget.run;
    _titleController = TextEditingController(text: widget.run.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _onDiscard() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: EnmaColors.background,
        title: Text('Discard run?', style: EnmaTypography.headingMedium()),
        content: Text(
          'This run and its GPS route will not be saved.',
          style: EnmaTypography.bodySecondary(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: EnmaColors.danger),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _onSave() async {
    if (_saving) return;
    setState(() => _saving = true);
    HapticFeedback.heavyImpact();

    try {
      final title = _titleController.text.trim().isEmpty
          ? _draftRun.title
          : _titleController.text.trim();
      final toSave = _draftRun.copyWith(title: title);
      final result = await ref.read(runsProvider.notifier).saveRun(toSave);
      if (!mounted) return;

      await _showCelebrationDialog(result.saved, result.brokenPrs);
      if (!mounted) return;
      ref.read(navigationProvider.notifier).selectTab(EnmaTab.history);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save run: $e'),
          backgroundColor: EnmaColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showCelebrationDialog(
    RunRecord saved,
    List<String> brokenPrs,
  ) async {
    final useMiles = ref.read(profileProvider).useMiles;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: EnmaColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: EnmaColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: EnmaColors.accent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Great Effort!',
                style: EnmaTypography.headingLarge(),
              ),
              const SizedBox(height: 6),
              Text(
                '${UnitFormatter.formatDistanceWithUnit(saved.distanceMeters, useMiles: useMiles)} saved to your run history.',
                style: EnmaTypography.bodySecondary(),
                textAlign: TextAlign.center,
              ),
              if (brokenPrs.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: brokenPrs
                      .map((pr) => PrBadge(label: 'New PR • $pr'))
                      .toList(),
                ),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('View in History'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final useMiles = ref.watch(profileProvider).useMiles;
    final dateText = DateFormat('EEE, MMM d • h:mm a').format(_draftRun.startedAt);

    return Scaffold(
      backgroundColor: EnmaColors.background,
      appBar: AppBar(
        title: const Text('Run Summary'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: _onDiscard,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(dateText, style: EnmaTypography.bodySecondary(fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              style: EnmaTypography.headingMedium(),
              decoration: const InputDecoration(
                labelText: 'Run title',
                hintText: 'Morning Run',
              ),
            ),
            const SizedBox(height: 16),
            RouteMapView(points: _draftRun.points, height: 220),
            const SizedBox(height: 16),
            EnmaCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'DISTANCE',
                          value: UnitFormatter.formatDistance(
                            _draftRun.distanceMeters,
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
                            _draftRun.durationSeconds,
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
                            _draftRun.avgPaceSecondsPerKm,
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
                            _draftRun.elevationGainMeters,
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
                            _draftRun.maxElevationMeters,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.elevationUnit(useMiles: useMiles),
                          valueFontSize: 22,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'STEPS',
                          value: '${_draftRun.steps}',
                          valueFontSize: 22,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'CALORIES',
                          value: '${_draftRun.calories}',
                          unit: 'kcal',
                          valueFontSize: 22,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  final photoPath = await Navigator.of(context).push<String?>(
                    MaterialPageRoute<String?>(
                      builder: (_) => RunCameraScreen(run: _draftRun),
                    ),
                  );
                  if (photoPath != null && mounted) {
                    setState(() {
                      _draftRun = _draftRun.copyWith(photoPath: photoPath);
                    });
                  }
                },
                icon: const Icon(Icons.camera_alt_rounded,
                    color: EnmaColors.accent),
                label: Text(
                  _draftRun.photoPath != null
                      ? 'Retake / Share Photo Card'
                      : 'Add photo',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _saving ? null : _onDiscard,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: EnmaColors.danger,
                        side: const BorderSide(color: EnmaColors.border),
                      ),
                      child: const Text('Discard'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _onSave,
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save run'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
