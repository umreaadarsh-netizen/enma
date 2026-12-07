import 'package:material_ui/material_ui.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// ENMA athletic wordmark and forward-leaning orange stride emblem.
class EnmaLogo extends StatelessWidget {
  const EnmaLogo({
    super.key,
    this.fontSize = 24,
    this.showMark = true,
    this.primaryColor = EnmaColors.textPrimary,
    this.accentColor = EnmaColors.accent,
  });

  final double fontSize;
  final bool showMark;
  final Color primaryColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final markHeight = fontSize * 0.85;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showMark) ...[
          CustomPaint(
            size: Size(markHeight * 0.95, markHeight),
            painter: _EnmaMarkPainter(
              primaryColor: primaryColor,
              accentColor: accentColor,
            ),
          ),
          const SizedBox(width: 8),
        ],
        RichText(
          text: TextSpan(
            style: EnmaTypography.wordmark(
              fontSize: fontSize,
              color: primaryColor,
            ),
            children: [
              const TextSpan(text: 'EN'),
              TextSpan(
                text: 'MA',
                style: TextStyle(color: accentColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EnmaMarkPainter extends CustomPainter {
  const _EnmaMarkPainter({
    required this.primaryColor,
    required this.accentColor,
  });

  final Color primaryColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final orangePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    final basePaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    final primaryPath = Path()
      ..moveTo(w * 0.22, h)
      ..lineTo(w * 0.56, 0)
      ..lineTo(w * 0.88, 0)
      ..lineTo(w * 0.54, h)
      ..close();

    final secondaryPath = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.24, h * 0.34)
      ..lineTo(w * 0.44, h * 0.34)
      ..lineTo(w * 0.20, h)
      ..close();

    canvas.drawPath(secondaryPath, basePaint);
    canvas.drawPath(primaryPath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant _EnmaMarkPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.accentColor != accentColor;
}
