import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Stop button requiring a continuous 1.5-second press-and-hold to prevent accidental stops.
class HoldToStopButton extends StatefulWidget {
  const HoldToStopButton({
    super.key,
    required this.onCompleted,
    this.holdDuration = const Duration(milliseconds: 1500),
  });

  final VoidCallback onCompleted;
  final Duration holdDuration;

  @override
  State<HoldToStopButton> createState() => _HoldToStopButtonState();
}

class _HoldToStopButtonState extends State<HoldToStopButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_completed) {
          _completed = true;
          HapticFeedback.heavyImpact();
          widget.onCompleted();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startHold() {
    _completed = false;
    HapticFeedback.selectionClick();
    _controller.forward(from: 0);
  }

  void _cancelHold() {
    if (!_completed && _controller.isAnimating) {
      _controller.reverse();
    } else if (!_completed) {
      _controller.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _cancelHold(),
      onTapCancel: _cancelHold,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _controller.value;
          return Container(
            height: 54,
            decoration: BoxDecoration(
              color: EnmaColors.textPrimary,
              borderRadius: BorderRadius.circular(27),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress,
                    heightFactor: 1,
                    child: Container(color: EnmaColors.accent),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.stop_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      progress > 0.05 ? 'Keep holding...' : 'Hold to stop',
                      style: EnmaTypography.buttonLabel().copyWith(
                        fontSize: 15,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
