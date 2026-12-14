import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light({bool highContrast = false}) => _build(
    Brightness.light,
    highContrast ? _highContrastLight : AutoCareColors.light,
    borderWidth: highContrast ? 2.0 : 1.5,
  );

  static ThemeData dark({bool highContrast = false}) => _build(
    Brightness.dark,
    highContrast ? _highContrastDark : AutoCareColors.dark,
    borderWidth: highContrast ? 2.0 : 1.5,
  );

  static final AutoCareColors _highContrastLight = AutoCareColors.light
      .copyWith(
        ink: const Color(0xFF000000),
        muted: const Color(0xFF232D30),
        line: const Color(0xFF6B7B7E),
        accent: const Color(0xFF12454A),
      );

  static final AutoCareColors _highContrastDark = AutoCareColors.dark.copyWith(
    ink: const Color(0xFFFFFFFF),
    muted: const Color(0xFFC8D4D6),
    line: const Color(0xFF6A7D82),
    accent: const Color(0xFF74C2C9),
  );

  static ThemeData _build(
    Brightness brightness,
    AutoCareColors c, {
    double borderWidth = 1.5,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      secondary: c.accent,
      onSecondary: c.onAccent,
      error: c.overdue,
      onError: c.surface,
      errorContainer: c.overdueTint,
      onErrorContainer: c.ink,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      outline: c.line,
      surfaceContainerHighest: c.card,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: AppTypography.bodyFont,
      textTheme: AppTypography.textTheme(c.ink, c.muted),
      scaffoldBackgroundColor: c.stage,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.stage,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.h2(c.ink),
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: AppTypography.body(c.muted),
        errorStyle: AppTypography.small(c.overdue),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: c.line, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: c.line, width: borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: c.accent, width: borderWidth),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: c.overdue, width: borderWidth),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
          borderSide: BorderSide(color: c.overdue, width: borderWidth),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: AppTypography.label(c.onAccent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.accent,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: BorderSide(color: c.accent, width: 1.5),
          textStyle: AppTypography.label(c.accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: AppTypography.small(c.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.field),
        ),
      ),
    );
  }
}
