import 'package:flutter/material.dart';

/// Shared visual tokens. Update these values from the Figma design system (#48)
/// so every feature screen stays consistent automatically.
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF0E7C66);
  static const Color surface = Color(0xFFF8FAF9);
  static const Color error = Color(0xFFC62828);
  static const Color warning = Color(0xFFEF6C00);
  static const Color success = Color(0xFF2E7D32);
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class AppRadii {
  const AppRadii._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
}
