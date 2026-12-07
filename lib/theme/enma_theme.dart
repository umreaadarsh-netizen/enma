import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'enma_colors.dart';
import 'enma_typography.dart';

/// Builds the clean light Material 3 theme for ENMA.
abstract final class EnmaTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: EnmaColors.accent,
      onPrimary: EnmaColors.textOnAccent,
      secondary: EnmaColors.accent,
      onSecondary: EnmaColors.textOnAccent,
      surface: EnmaColors.surface,
      onSurface: EnmaColors.textPrimary,
      error: EnmaColors.danger,
      onError: EnmaColors.textOnAccent,
      outline: EnmaColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: EnmaColors.background,
      textTheme: EnmaTypography.buildTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: EnmaColors.background,
        foregroundColor: EnmaColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: EnmaColors.surface,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        titleTextStyle: EnmaTypography.headingMedium(),
      ),
      cardTheme: CardThemeData(
        color: EnmaColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EnmaColors.cardRadius),
          side: const BorderSide(color: EnmaColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: EnmaColors.border,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EnmaColors.accent,
          foregroundColor: EnmaColors.textOnAccent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EnmaColors.buttonRadius),
          ),
          textStyle: EnmaTypography.buttonLabel(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: EnmaColors.textPrimary,
          side: const BorderSide(color: EnmaColors.border, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EnmaColors.buttonRadius),
          ),
          textStyle: EnmaTypography.buttonLabel(color: EnmaColors.textPrimary),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EnmaColors.surfaceSubtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EnmaColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EnmaColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: EnmaColors.accent, width: 1.5),
        ),
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }
}
