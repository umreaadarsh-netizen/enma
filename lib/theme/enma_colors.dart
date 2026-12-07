import 'package:material_ui/material_ui.dart';

/// Centralized color and shape tokens for ENMA's clean light Strava-inspired theme.
/// All app colors live here so palette updates require editing only this file.
abstract final class EnmaColors {
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF7F7FA);
  static const Color border = Color(0xFFE6E6EA);

  static const Color accent = Color(0xFFFC4C02);
  static const Color accentPressed = Color(0xFFE04300);
  static const Color accentSoft = Color(0x1AFC4C02);

  static const Color textPrimary = Color(0xFF242428);
  static const Color textSecondary = Color(0xFF6D6D78);
  static const Color textMuted = Color(0xFF9E9EA8);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);

  static const Color shadowDark = Color(0xCC000000);

  static const double cardRadius = 12.0;
  static const double buttonRadius = 12.0;
}
