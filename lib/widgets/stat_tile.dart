import 'package:material_ui/material_ui.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Displays a small uppercase gray label above a large bold athletic stat number.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.valueFontSize = 28,
    this.valueColor = EnmaColors.textPrimary,
    this.alignment = CrossAxisAlignment.start,
  });

  final String label;
  final String value;
  final String? unit;
  final double valueFontSize;
  final Color valueColor;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          label.toUpperCase(),
          style: EnmaTypography.statLabel(),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: EnmaTypography.statValue(
                  fontSize: valueFontSize,
                  color: valueColor,
                ),
              ),
            ),
            if (unit != null && unit!.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                unit!,
                style: EnmaTypography.bodySecondary(fontSize: 12).copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
