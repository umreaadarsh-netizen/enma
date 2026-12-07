import 'dart:io';
import 'dart:ui' as ui;

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/run_record.dart';
import '../providers/profile_provider.dart';
import '../providers/runs_provider.dart';
import '../services/unit_formatter.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/route_mini_preview.dart';

enum CardStatField {
  distance('Distance'),
  pace('Pace'),
  time('Time'),
  elevGain('Elev Gain'),
  steps('Steps'),
  maxElev('Max Elev');

  const CardStatField(this.label);
  final String label;
}

/// Full-screen Strava-style transparent text & route sticker overlay on a run photo.
class StatsCardScreen extends ConsumerStatefulWidget {
  const StatsCardScreen({
    super.key,
    required this.run,
    required this.imagePath,
  });

  final RunRecord run;
  final String imagePath;

  @override
  ConsumerState<StatsCardScreen> createState() => _StatsCardScreenState();
}

class _StatsCardScreenState extends ConsumerState<StatsCardScreen> {
  static const List<double> _grayscaleMatrix = [
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ];

  final GlobalKey _cardKey = GlobalKey();

  bool _blackAndWhite = false;
  bool _orangeAccent = true;
  bool _alignRight = false;
  bool _showRoute = true;
  bool _showControls = true;
  bool _exporting = false;

  final Set<CardStatField> _enabledStats = Set.of(CardStatField.values);

  // Draggable & pinch-to-resize route sticker state.
  Offset _routeOffset = const Offset(20, 420);
  double _routeScale = 1.0;
  double _baseScale = 1.0;
  Offset _lastFocalPoint = Offset.zero;
  bool _initializedRouteOffset = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedRouteOffset) {
      final size = MediaQuery.sizeOf(context);
      _routeOffset = Offset(size.width - 172, size.height * 0.48);
      _initializedRouteOffset = true;
    }
  }

  Future<String?> _renderCardPng() async {
    final boundary =
        _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final bytes = byteData.buffer.asUint8List();
    final dir = await getTemporaryDirectory();
    final fileName =
        'enma_run_${DateTime.now().millisecondsSinceEpoch}.png';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> _onShare() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    HapticFeedback.mediumImpact();

    try {
      final pngPath = await _renderCardPng();
      if (pngPath == null) throw Exception('Could not capture card image.');

      if (widget.run.id != null) {
        await ref
            .read(runsProvider.notifier)
            .attachPhoto(widget.run.id!, widget.imagePath);
      }

      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(pngPath)],
          text: '${widget.run.title} • Tracked with ENMA',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share failed: $e'),
          backgroundColor: EnmaColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _onSaveToGallery() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    HapticFeedback.mediumImpact();

    try {
      final hasAccess = await Gal.hasPermission(toAlbum: true);
      if (!hasAccess) {
        final granted = await Gal.requestPermission(toAlbum: true);
        if (!granted) {
          throw Exception('Gallery permission was denied.');
        }
      }

      final pngPath = await _renderCardPng();
      if (pngPath == null) throw Exception('Could not capture card image.');

      await Gal.putImage(pngPath, album: 'ENMA');
      if (widget.run.id != null) {
        await ref
            .read(runsProvider.notifier)
            .attachPhoto(widget.run.id!, widget.imagePath);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Saved high-res card to Gallery!')),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save to gallery: $e'),
          backgroundColor: EnmaColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openCustomizeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: EnmaColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void toggleAll(VoidCallback update) {
            setState(update);
            setSheetState(() {});
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: EnmaColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Customize Card',
                        style: EnmaTypography.headingMedium()),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('B&W Filter'),
                          selected: _blackAndWhite,
                          selectedColor: EnmaColors.accentSoft,
                          checkmarkColor: EnmaColors.accent,
                          onSelected: (v) =>
                              toggleAll(() => _blackAndWhite = v),
                        ),
                        FilterChip(
                          label: Text(_orangeAccent
                              ? 'Text: Orange'
                              : 'Text: White'),
                          selected: _orangeAccent,
                          selectedColor: EnmaColors.accentSoft,
                          checkmarkColor: EnmaColors.accent,
                          onSelected: (v) =>
                              toggleAll(() => _orangeAccent = v),
                        ),
                        FilterChip(
                          label: Text(_alignRight
                              ? 'Column: Right'
                              : 'Column: Left'),
                          selected: _alignRight,
                          selectedColor: EnmaColors.accentSoft,
                          checkmarkColor: EnmaColors.accent,
                          onSelected: (v) => toggleAll(() => _alignRight = v),
                        ),
                        FilterChip(
                          label: const Text('Route Line'),
                          selected: _showRoute && widget.run.points.isNotEmpty,
                          selectedColor: EnmaColors.accentSoft,
                          checkmarkColor: EnmaColors.accent,
                          onSelected: widget.run.points.isEmpty
                              ? null
                              : (v) => toggleAll(() => _showRoute = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('VISIBLE STATS', style: EnmaTypography.statLabel()),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CardStatField.values.map((field) {
                        final active = _enabledStats.contains(field);
                        return FilterChip(
                          label: Text(field.label),
                          selected: active,
                          selectedColor: EnmaColors.accentSoft,
                          checkmarkColor: EnmaColors.accent,
                          onSelected: (selected) {
                            toggleAll(() {
                              if (selected) {
                                _enabledStats.add(field);
                              } else {
                                _enabledStats.remove(field);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _statValue(CardStatField field, bool useMiles) {
    final r = widget.run;
    switch (field) {
      case CardStatField.distance:
        return '${UnitFormatter.formatDistance(r.distanceMeters, useMiles: useMiles)} ${UnitFormatter.distanceUnit(useMiles: useMiles)}';
      case CardStatField.pace:
        return '${UnitFormatter.formatPace(r.avgPaceSecondsPerKm, useMiles: useMiles)} ${UnitFormatter.paceUnit(useMiles: useMiles)}';
      case CardStatField.time:
        return UnitFormatter.formatDuration(r.durationSeconds);
      case CardStatField.elevGain:
        return '${UnitFormatter.formatElevation(r.elevationGainMeters, useMiles: useMiles)} ${UnitFormatter.elevationUnit(useMiles: useMiles)}';
      case CardStatField.steps:
        return '${r.steps}';
      case CardStatField.maxElev:
        return '${UnitFormatter.formatElevation(r.maxElevationMeters, useMiles: useMiles)} ${UnitFormatter.elevationUnit(useMiles: useMiles)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final useMiles = ref.watch(profileProvider).useMiles;
    final valueColor = _orangeAccent ? EnmaColors.accent : Colors.white;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Exportable high-res card canvas
          RepaintBoundary(
            key: _cardKey,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _showControls = !_showControls),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColorFiltered(
                    colorFilter: _blackAndWhite
                        ? const ColorFilter.matrix(_grayscaleMatrix)
                        : const ColorFilter.mode(
                            Colors.transparent,
                            BlendMode.dst,
                          ),
                    child: Image.file(
                      File(widget.imagePath),
                      fit: BoxFit.cover,
                    ),
                  ),

                  // Subtle legibility vignette in upper corners (no solid boxes!)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.36),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),

                  // Clean vertical column of wordmark + 6 stats (no boxes/backgrounds)
                  Positioned(
                    top: topPadding + 56,
                    left: _alignRight ? null : 24,
                    right: _alignRight ? 24 : null,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'ENMA',
                          style: EnmaTypography.cardOverlayWordmark(
                            fontSize: 26,
                            color: valueColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ...CardStatField.values
                            .where(_enabledStats.contains)
                            .map(
                              (field) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      field.label,
                                      textAlign: TextAlign.center,
                                      style: EnmaTypography.cardOverlayLabel(),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      _statValue(field, useMiles),
                                      textAlign: TextAlign.center,
                                      style: EnmaTypography.cardOverlayValue(
                                        color: valueColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),

                  // Draggable & pinch-resizable GPS route sticker
                  if (_showRoute && widget.run.points.isNotEmpty)
                    Positioned(
                      left: _routeOffset.dx,
                      top: _routeOffset.dy,
                      child: GestureDetector(
                        onScaleStart: (details) {
                          _baseScale = _routeScale;
                          _lastFocalPoint = details.focalPoint;
                        },
                        onScaleUpdate: (details) {
                          setState(() {
                            final delta = details.focalPoint - _lastFocalPoint;
                            _lastFocalPoint = details.focalPoint;
                            _routeOffset += delta;
                            _routeScale =
                                (_baseScale * details.scale).clamp(0.55, 2.5);
                          });
                        },
                        child: SizedBox(
                          width: 145 * _routeScale,
                          height: 115 * _routeScale,
                          child: RouteMiniPreview(
                            points: widget.run.points,
                            strokeWidth: 5.0,
                            lineColor: EnmaColors.accent,
                            startDotColor: Colors.white,
                            endDotColor: EnmaColors.accent,
                            showBackgroundGrid: false,
                            padding: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Non-exported UI controls
          if (_showControls) ...[
            Positioned(
              top: topPadding + 8,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _OverlayCircleButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                  Row(
                    children: [
                      _OverlayPillButton(
                        icon: Icons.contrast_rounded,
                        label: 'B&W',
                        active: _blackAndWhite,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _blackAndWhite = !_blackAndWhite);
                        },
                      ),
                      const SizedBox(width: 8),
                      _OverlayCircleButton(
                        icon: Icons.tune_rounded,
                        tooltip: 'Customize',
                        onTap: _openCustomizeSheet,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.65),
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: _exporting
                            ? null
                            : () => Navigator.of(context).pop(true),
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        label: const Text('Retake'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 50,
                    width: 54,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.black.withValues(alpha: 0.65),
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      onPressed: _exporting ? null : _onSaveToGallery,
                      child: const Icon(Icons.download_rounded),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _exporting ? null : _onShare,
                        icon: _exporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.ios_share_rounded, size: 20),
                        label: const Text('Share'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OverlayCircleButton extends StatelessWidget {
  const _OverlayCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _OverlayPillButton extends StatelessWidget {
  const _OverlayPillButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? EnmaColors.accent
          : Colors.black.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 5),
              Text(
                label,
                style: EnmaTypography.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
