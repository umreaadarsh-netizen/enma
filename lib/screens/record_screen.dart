import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

import '../providers/profile_provider.dart';
import '../providers/run_recorder_provider.dart';
import '../services/permission_service.dart';
import '../services/unit_formatter.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/enma_card.dart';
import '../widgets/enma_logo.dart';
import '../widgets/hold_to_stop_button.dart';
import '../widgets/motivational_quote_banner.dart';
import '../widgets/pulse_start_button.dart';
import '../widgets/stat_tile.dart';
import 'run_summary_screen.dart';

/// Live GPS run recording screen with OpenStreetMap trail, foreground tracking,
/// pause/resume/hold-to-stop controls, and rotating motivational quotes.
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  static const LatLng _fallbackCenter = LatLng(37.7749, -122.4194);

  final MapController _mapController = MapController();
  bool _autoFollow = true;
  bool _isRequestingPermissions = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(runRecorderProvider.notifier).fetchInitialLocation();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _onStartPressed() async {
    if (_isRequestingPermissions) return;
    setState(() => _isRequestingPermissions = true);

    try {
      final result = await PermissionService.ensureRunPermissions(context);
      if (!mounted) return;

      if (!result.canRecord) {
        _showPermissionFailure(
          result.failureMessage ?? 'Location access is required.',
          permanentlyDenied: result.permanentlyDenied,
        );
        return;
      }

      setState(() => _autoFollow = true);
      await ref.read(runRecorderProvider.notifier).startRun(
            enableSteps: result.hasActivityRecognition,
          );
    } finally {
      if (mounted) {
        setState(() => _isRequestingPermissions = false);
      }
    }
  }

  void _showPermissionFailure(
    String message, {
    bool permanentlyDenied = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: EnmaColors.textPrimary,
          behavior: SnackBarBehavior.floating,
          content: Text(
            message,
            style: EnmaTypography.body(color: Colors.white, fontSize: 13),
          ),
          action: permanentlyDenied
              ? SnackBarAction(
                  label: 'Settings',
                  textColor: EnmaColors.accent,
                  onPressed: openAppSettings,
                )
              : null,
        ),
      );
  }

  void _onStopCompleted() {
    final profile = ref.read(profileProvider);
    final finishedRun = ref
        .read(runRecorderProvider.notifier)
        .stopAndBuildRun(weightKg: profile.weightKg);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RunSummaryScreen(run: finishedRun),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recorder = ref.watch(runRecorderProvider);
    final profile = ref.watch(profileProvider);
    final useMiles = profile.useMiles;

    ref.listen<RunRecorderState>(runRecorderProvider, (prev, next) {
      if (_autoFollow &&
          next.currentLatLng != null &&
          next.currentLatLng != prev?.currentLatLng) {
        try {
          _mapController.move(
            next.currentLatLng!,
            _mapController.camera.zoom < 15 ? 16.5 : _mapController.camera.zoom,
          );
        } catch (_) {
          // Map controller may not be attached during initial frame.
        }
      }
    });

    final center = recorder.currentLatLng ?? _fallbackCenter;
    final polyPoints =
        recorder.routePoints.map((p) => p.toLatLng()).toList(growable: false);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const EnmaLogo(fontSize: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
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
                        Icons.directions_run_rounded,
                        size: 15,
                        color: EnmaColors.accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Run',
                        style: EnmaTypography.body(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: EnmaColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Top half: live OpenStreetMap + GPS chip + orange 5px route
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(EnmaColors.cardRadius),
                  border: Border.all(color: EnmaColors.border),
                  color: EnmaColors.surfaceSubtle,
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: center,
                        initialZoom: 16.0,
                        onPositionChanged: (camera, hasGesture) {
                          if (hasGesture && _autoFollow) {
                            setState(() => _autoFollow = false);
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.enma.enma',
                        ),
                        if (polyPoints.length >= 2)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: polyPoints,
                                strokeWidth: 5.0,
                                color: EnmaColors.accent,
                                strokeCap: StrokeCap.round,
                                strokeJoin: StrokeJoin.round,
                              ),
                            ],
                          ),
                        if (recorder.currentLatLng != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: recorder.currentLatLng!,
                                width: 26,
                                height: 26,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: EnmaColors.accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: EnmaColors.accent
                                            .withValues(alpha: 0.45),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),

                    // GPS signal chip
                    Positioned(
                      top: 10,
                      left: 10,
                      child: _GpsSignalChip(
                        gpsState: recorder.gpsState,
                        accuracy: recorder.lastAccuracyMeters,
                      ),
                    ),

                    // Recenter button when user pans away
                    if (!_autoFollow && recorder.currentLatLng != null)
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Material(
                          color: Colors.white,
                          elevation: 2,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Follow my location',
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _autoFollow = true);
                              _mapController.move(
                                recorder.currentLatLng!,
                                16.5,
                              );
                            },
                            icon: const Icon(
                              Icons.my_location_rounded,
                              color: EnmaColors.accent,
                            ),
                          ),
                        ),
                      ),

                    if (recorder.errorMessage != null)
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: Material(
                          color: EnmaColors.textPrimary.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: EnmaColors.warning,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    recorder.errorMessage!,
                                    style: EnmaTypography.body(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Live stats card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: EnmaCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'TIME',
                          value: UnitFormatter.formatDuration(
                            recorder.elapsedSeconds,
                          ),
                          valueFontSize: 30,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 42,
                        color: EnmaColors.border,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StatTile(
                          label: 'DISTANCE',
                          value: UnitFormatter.formatDistance(
                            recorder.distanceMeters,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.distanceUnit(useMiles: useMiles),
                          valueFontSize: 30,
                          valueColor: EnmaColors.accent,
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'PACE',
                          value: UnitFormatter.formatPace(
                            recorder.currentPaceSecPerKm > 0
                                ? recorder.currentPaceSecPerKm
                                : recorder.avgPaceSecPerKm,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.paceUnit(useMiles: useMiles),
                          valueFontSize: 24,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: EnmaColors.border,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StatTile(
                          label: 'ELEVATION GAIN',
                          value: UnitFormatter.formatElevation(
                            recorder.elevationGainMeters,
                            useMiles: useMiles,
                          ),
                          unit: UnitFormatter.elevationUnit(useMiles: useMiles),
                          valueFontSize: 24,
                        ),
                      ),
                    ],
                  ),
                  if (recorder.isActive) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'STEPS',
                          style: EnmaTypography.statLabel(),
                        ),
                        Text(
                          '${recorder.steps}',
                          style: EnmaTypography.statValue(fontSize: 18),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Controls + motivational quote
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: recorder.isActive
                ? Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: recorder.status == RunStatus.recording
                              ? OutlinedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(runRecorderProvider.notifier)
                                        .pauseRun();
                                  },
                                  icon: const Icon(Icons.pause_rounded),
                                  label: const Text('Pause'),
                                )
                              : ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    ref
                                        .read(runRecorderProvider.notifier)
                                        .resumeRun();
                                  },
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Resume'),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: HoldToStopButton(
                          onCompleted: _onStopCompleted,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PulseStartButton(
                        label: _isRequestingPermissions
                            ? 'Checking permissions...'
                            : 'Start run',
                        onPressed: _onStartPressed,
                      ),
                      const SizedBox(height: 10),
                      const MotivationalQuoteBanner(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _GpsSignalChip extends StatelessWidget {
  const _GpsSignalChip({
    required this.gpsState,
    required this.accuracy,
  });

  final GpsSignalState gpsState;
  final double? accuracy;

  @override
  Widget build(BuildContext context) {
    final (label, dotColor) = switch (gpsState) {
      GpsSignalState.strong => ('GPS strong', EnmaColors.success),
      GpsSignalState.weak => ('GPS weak', EnmaColors.warning),
      GpsSignalState.searching => ('GPS searching', EnmaColors.accent),
      GpsSignalState.unavailable => ('GPS off', EnmaColors.danger),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EnmaColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: EnmaTypography.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: EnmaColors.textPrimary,
            ),
          ),
          if (accuracy != null && accuracy!.isFinite && accuracy! <= 50) ...[
            const SizedBox(width: 4),
            Text(
              '±${accuracy!.round()}m',
              style: EnmaTypography.bodySecondary(fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
