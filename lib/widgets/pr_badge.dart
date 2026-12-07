import 'package:material_ui/material_ui.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Orange athletic badge for personal records.
class PrBadge extends StatelessWidget {
  const PrBadge({super.key, this.label = 'New PR'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: EnmaColors.accent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, size: 13, color: Colors.white),
          const SizedBox(width: 2),
          Text(
            label,
            style: EnmaTypography.statLabel(color: Colors.white).copyWith(
              fontSize: 10,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}
