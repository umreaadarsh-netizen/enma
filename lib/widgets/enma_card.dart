import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/enma_colors.dart';

/// Standard ENMA card container with 12px radius, white background, and 1px #E6E6EA border.
class EnmaCard extends StatelessWidget {
  const EnmaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(EnmaColors.cardRadius);
    final shape = RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(
        color: borderColor ?? EnmaColors.border,
        width: 1,
      ),
    );

    return Material(
      color: backgroundColor ?? EnmaColors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              borderRadius: radius,
              onTap: () {
                HapticFeedback.lightImpact();
                onTap!();
              },
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}
