import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'enma_colors.dart';

/// Typography pairing bold sans-serif headings & large tabular numbers with clean labels.
abstract final class EnmaTypography {
  static TextStyle wordmark({
    double fontSize = 24,
    Color color = EnmaColors.textPrimary,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: 1.4,
        color: color,
        height: 1.0,
      );

  static TextStyle headingLarge({Color color = EnmaColors.textPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: color,
        height: 1.1,
      );

  static TextStyle headingMedium({Color color = EnmaColors.textPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        color: color,
        height: 1.15,
      );

  static TextStyle headingSmall({Color color = EnmaColors.textPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        color: color,
        height: 1.2,
      );

  static TextStyle statHero({Color color = EnmaColors.textPrimary}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 44,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: color,
        height: 1.05,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle statValue({
    double fontSize = 28,
    Color color = EnmaColors.textPrimary,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: color,
        height: 1.08,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle statLabel({Color color = EnmaColors.textSecondary}) =>
      GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: color,
        height: 1.2,
      );

  static TextStyle body({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = EnmaColors.textPrimary,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: 1.4,
      );

  static TextStyle bodySecondary({double fontSize = 13}) => GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: FontWeight.w400,
        color: EnmaColors.textSecondary,
        height: 1.4,
      );

  static TextStyle buttonLabel({Color color = EnmaColors.textOnAccent}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
        color: color,
      );

  /// Rounded display font used for the aesthetic photo Stats Card overlay.
  static TextStyle cardOverlayWordmark({
    double fontSize = 24,
    Color color = EnmaColors.accent,
  }) =>
      GoogleFonts.nunito(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: 1.5,
        color: color,
        height: 1.0,
        shadows: const [
          Shadow(
            color: Color(0xD9000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      );

  static TextStyle cardOverlayLabel({Color color = Colors.white}) =>
      GoogleFonts.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: color,
        height: 1.15,
        shadows: const [
          Shadow(
            color: Color(0xE6000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      );

  static TextStyle cardOverlayValue({Color color = EnmaColors.accent}) =>
      GoogleFonts.nunito(
        fontSize: 28,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.4,
        color: color,
        height: 1.08,
        fontFeatures: const [FontFeature.tabularFigures()],
        shadows: const [
          Shadow(
            color: Color(0xE6000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      );

  static TextTheme buildTextTheme() {
    final base = GoogleFonts.interTextTheme(ThemeData.light().textTheme);
    return base.copyWith(
      displayLarge: statHero(),
      displayMedium: statValue(fontSize: 36),
      headlineLarge: headingLarge(),
      headlineMedium: headingMedium(),
      headlineSmall: headingSmall(),
      titleMedium: body(fontSize: 16, fontWeight: FontWeight.w600),
      bodyLarge: body(fontSize: 15),
      bodyMedium: body(fontSize: 14),
      bodySmall: bodySecondary(fontSize: 12),
      labelSmall: statLabel(),
    );
  }
}
