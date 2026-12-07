import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Clear, athletic explanation modal shown before requesting an Android permission.
class PermissionExplainerSheet extends StatelessWidget {
  const PermissionExplainerSheet({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.primaryLabel,
    this.secondaryLabel = 'Not now',
  });

  final IconData icon;
  final String title;
  final String description;
  final String primaryLabel;
  final String secondaryLabel;

  static Future<bool> show(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    String primaryLabel = 'Continue',
    String secondaryLabel = 'Skip',
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: EnmaColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => PermissionExplainerSheet(
        icon: icon,
        title: title,
        description: description,
        primaryLabel: primaryLabel,
        secondaryLabel: secondaryLabel,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
            const SizedBox(height: 20),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: EnmaColors.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: EnmaColors.accent, size: 28),
            ),
            const SizedBox(height: 16),
            Text(title, style: EnmaTypography.headingMedium()),
            const SizedBox(height: 8),
            Text(
              description,
              style: EnmaTypography.body(
                fontSize: 14,
                color: EnmaColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Navigator.of(context).pop(true);
                },
                child: Text(primaryLabel),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(secondaryLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
