import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Large orange "Start run" button with a subtle pulsing halo animation.
class PulseStartButton extends StatefulWidget {
  const PulseStartButton({
    super.key,
    required this.onPressed,
    this.label = 'Start run',
  });

  final VoidCallback onPressed;
  final String label;

  @override
  State<PulseStartButton> createState() => _PulseStartButtonState();
}

class _PulseStartButtonState extends State<PulseStartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulseScale;
  late final Animation<double> _pulseOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();

    _pulseScale = Tween<double>(begin: 1.0, end: 1.09).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _pulseOpacity = Tween<double>(begin: 0.34, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Transform.scale(
              scale: _pulseScale.value,
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: EnmaColors.accent.withValues(
                    alpha: _pulseOpacity.value,
                  ),
                ),
              ),
            );
          },
        ),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: EnmaColors.accent,
              foregroundColor: EnmaColors.textOnAccent,
              elevation: 3,
              shadowColor: EnmaColors.accent.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            onPressed: () {
              HapticFeedback.heavyImpact();
              widget.onPressed();
            },
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: Text(
              widget.label,
              style: EnmaTypography.buttonLabel().copyWith(fontSize: 18),
            ),
          ),
        ),
      ],
    );
  }
}
