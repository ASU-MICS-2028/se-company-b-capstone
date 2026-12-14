// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Nkenten AutoCare';

  @override
  String get errorGeneric => 'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get commonDone => 'Terminé';

  @override
  String get comfortButtonLabel => 'Réglages de confort';

  @override
  String get comfortSheetTitle => 'Rendez l\'application confortable';

  @override
  String get comfortSheetSubtitle => 'Modifiez-les à tout moment dans Compte.';

  @override
  String get comfortLargerText => 'Gros caractères';

  @override
  String get comfortLargerTextHint => 'Agrandit tous les mots';

  @override
  String get comfortHighContrast => 'Contraste élevé';

  @override
  String get comfortHighContrastHint =>
      'Texte plus foncé et contours plus marqués';

  @override
  String get comfortReadAloud => 'Lire les écrans à voix haute';

  @override
  String get comfortReadAloudHint =>
      'Touchez le haut-parleur d\'un écran pour l\'écouter';

  @override
  String get comfortReduceMotion => 'Réduire les animations';

  @override
  String get comfortReduceMotionHint =>
      'Pas d\'animations, seulement des messages';

  @override
  String get comfortDarkMode => 'Mode sombre';

  @override
  String get comfortDarkModeHint => 'Plus doux pour les yeux la nuit';

  @override
  String get comfortLanguage => 'Langue';

  @override
  String get comfortLanguageSystem => 'Réglage du téléphone';

  @override
  String get comfortLanguageEnglish => 'English';

  @override
  String get comfortLanguageFrench => 'Français';
}
