import 'package:flutter/material.dart';

/// Raw Figma v2 palette constants (`Nkenten AutoCare`, node `7:948`, `48:84`, `54:744`).
/// Prefer `context.colors` (`AutoCareColors`) inside widgets so Light and Dark modes
/// adapt automatically.
class AppColors {
  const AppColors._();

  // Light palette
  static const Color stage = Color(0xFFF2F5F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFE9EFED);
  static const Color ink = Color(0xFF121A1C);
  static const Color muted = Color(0xFF4E5B5E);
  static const Color line = Color(0xFFD9E2E0);
  static const Color accent = Color(0xFF1E5F66);
  static const Color onAccent = Color(0xFFFFFFFF);

  static const Color overdue = Color(0xFFA3261C);
  static const Color overdueTint = Color(0xFFF8E5E2);
  static const Color warn = Color(0xFF8A5A00);
  static const Color warnTint = Color(0xFFF7EED9);
  static const Color ok = Color(0xFF2E6B3F);
  static const Color okTint = Color(0xFFE8F1EA);
  static const Color unknown = Color(0xFF4E5B5E);
  static const Color unknownTint = Color(0xFFE6ECEA);

  // Dark palette (Figma `54:744`)
  static const Color darkStage = Color(0xFF131718);
  static const Color darkSurface = Color(0xFF1B2123);
  static const Color darkCard = Color(0xFF232B2D);
  static const Color darkInk = Color(0xFFE3E8E7);
  static const Color darkMuted = Color(0xFF9AA6A8);
  static const Color darkLine = Color(0xFF2E383B);
  static const Color darkAccent = Color(0xFF4F979D);
  static const Color darkOnAccent = Color(0xFF0D1A1C);

  static const Color darkOverdue = Color(0xFFD08A80);
  static const Color darkOverdueTint = Color(0xFF2E2120);
  static const Color darkWarn = Color(0xFFE0B25C);
  static const Color darkWarnTint = Color(0xFF2C261A);
  static const Color darkOk = Color(0xFF7BB88D);
  static const Color darkOkTint = Color(0xFF1E2B22);
  static const Color darkUnknown = Color(0xFF9AA6A8);
  static const Color darkUnknownTint = Color(0xFF232B2D);

  // Legacy aliases kept for backwards compatibility
  static const Color primary = accent;
  static const Color error = overdue;
  static const Color warning = warn;
  static const Color success = ok;
}

class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadii {
  const AppRadii._();

  static const double xs = 2;
  static const double tag = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double field = 14;
  static const double lg = 16;
  static const double banner = 18;
  static const double navPill = 28;
  static const double pill = 999;
}

class AppShadows {
  const AppShadows._();

  /// Figma `shadow/card`: (0, 2), blur 10, #4F331F at 5%.
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0D4F331F),
      offset: Offset(0, 2),
      blurRadius: 10,
    ),
  ];

  /// Figma `shadow/button`: (0, 4), blur 12, #A8451F at 18%.
  static const List<BoxShadow> button = [
    BoxShadow(
      color: Color(0x2EA8451F),
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
  ];

  /// Figma `shadow/float`: (0, 6), blur 20, #4F331F at 10%.
  static const List<BoxShadow> float = [
    BoxShadow(
      color: Color(0x1A4F331F),
      offset: Offset(0, 6),
      blurRadius: 20,
    ),
  ];
}

/// Semantic ThemeExtension matching the Figma v2 variable collection.
@immutable
class AutoCareColors extends ThemeExtension<AutoCareColors> {
  const AutoCareColors({
    required this.stage,
    required this.surface,
    required this.card,
    required this.ink,
    required this.muted,
    required this.line,
    required this.accent,
    required this.onAccent,
    required this.overdue,
    required this.overdueTint,
    required this.warn,
    required this.warnTint,
    required this.ok,
    required this.okTint,
    required this.unknown,
    required this.unknownTint,
  });

  final Color stage;
  final Color surface;
  final Color card;
  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;
  final Color onAccent;
  final Color overdue;
  final Color overdueTint;
  final Color warn;
  final Color warnTint;
  final Color ok;
  final Color okTint;
  final Color unknown;
  final Color unknownTint;

  static const AutoCareColors light = AutoCareColors(
    stage: AppColors.stage,
    surface: AppColors.surface,
    card: AppColors.card,
    ink: AppColors.ink,
    muted: AppColors.muted,
    line: AppColors.line,
    accent: AppColors.accent,
    onAccent: AppColors.onAccent,
    overdue: AppColors.overdue,
    overdueTint: AppColors.overdueTint,
    warn: AppColors.warn,
    warnTint: AppColors.warnTint,
    ok: AppColors.ok,
    okTint: AppColors.okTint,
    unknown: AppColors.unknown,
    unknownTint: AppColors.unknownTint,
  );

  static const AutoCareColors dark = AutoCareColors(
    stage: AppColors.darkStage,
    surface: AppColors.darkSurface,
    card: AppColors.darkCard,
    ink: AppColors.darkInk,
    muted: AppColors.darkMuted,
    line: AppColors.darkLine,
    accent: AppColors.darkAccent,
    onAccent: AppColors.darkOnAccent,
    overdue: AppColors.darkOverdue,
    overdueTint: AppColors.darkOverdueTint,
    warn: AppColors.darkWarn,
    warnTint: AppColors.darkWarnTint,
    ok: AppColors.darkOk,
    okTint: AppColors.darkOkTint,
    unknown: AppColors.darkUnknown,
    unknownTint: AppColors.darkUnknownTint,
  );

  @override
  AutoCareColors copyWith({
    Color? stage,
    Color? surface,
    Color? card,
    Color? ink,
    Color? muted,
    Color? line,
    Color? accent,
    Color? onAccent,
    Color? overdue,
    Color? overdueTint,
    Color? warn,
    Color? warnTint,
    Color? ok,
    Color? okTint,
    Color? unknown,
    Color? unknownTint,
  }) {
    return AutoCareColors(
      stage: stage ?? this.stage,
      surface: surface ?? this.surface,
      card: card ?? this.card,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      overdue: overdue ?? this.overdue,
      overdueTint: overdueTint ?? this.overdueTint,
      warn: warn ?? this.warn,
      warnTint: warnTint ?? this.warnTint,
      ok: ok ?? this.ok,
      okTint: okTint ?? this.okTint,
      unknown: unknown ?? this.unknown,
      unknownTint: unknownTint ?? this.unknownTint,
    );
  }

  @override
  AutoCareColors lerp(ThemeExtension<AutoCareColors>? other, double t) {
    if (other is! AutoCareColors) return this;
    return AutoCareColors(
      stage: Color.lerp(stage, other.stage, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      overdue: Color.lerp(overdue, other.overdue, t)!,
      overdueTint: Color.lerp(overdueTint, other.overdueTint, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnTint: Color.lerp(warnTint, other.warnTint, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okTint: Color.lerp(okTint, other.okTint, t)!,
      unknown: Color.lerp(unknown, other.unknown, t)!,
      unknownTint: Color.lerp(unknownTint, other.unknownTint, t)!,
    );
  }
}

extension AutoCareThemeX on BuildContext {
  AutoCareColors get colors =>
      Theme.of(this).extension<AutoCareColors>() ?? AutoCareColors.light;
}
