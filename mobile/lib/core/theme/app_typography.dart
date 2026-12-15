import 'package:flutter/material.dart';

/// Typography scale matching Figma v2 (`Marcellus` headings + `DM Sans` UI).
class AppTypography {
  const AppTypography._();

  static const String displayFont = 'Marcellus';
  static const String bodyFont = 'DMSans';

  static TextStyle display(Color color) => TextStyle(
    fontFamily: displayFont,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle h1(Color color) => TextStyle(
    fontFamily: displayFont,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle h2(Color color) => TextStyle(
    fontFamily: displayFont,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle body(Color color) => TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle label(Color color) => TextStyle(
    fontFamily: bodyFont,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle small(Color color) => TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle caption(Color color) => TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: color,
  );

  static TextStyle captionBold(Color color) => TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: color,
  );

  static TextStyle overline(Color color) => TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.92,
    color: color,
  );

  static TextTheme textTheme(Color ink, Color muted) => TextTheme(
    headlineLarge: h1(ink),
    headlineMedium: h1(ink),
    headlineSmall: h2(ink),
    titleLarge: h2(ink),
    titleMedium: label(ink),
    titleSmall: small(ink).copyWith(fontWeight: FontWeight.w600),
    bodyLarge: body(ink),
    bodyMedium: small(ink),
    bodySmall: caption(muted),
    labelLarge: label(ink),
    labelMedium: caption(ink),
    labelSmall: caption(muted),
  );
}
