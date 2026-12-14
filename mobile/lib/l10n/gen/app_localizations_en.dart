// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nkenten AutoCare';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get commonDone => 'Done';

  @override
  String get comfortButtonLabel => 'Comfort settings';

  @override
  String get comfortSheetTitle => 'Make the app comfortable';

  @override
  String get comfortSheetSubtitle => 'Change these any time in Account.';

  @override
  String get comfortLargerText => 'Larger text';

  @override
  String get comfortLargerTextHint => 'Makes every word bigger';

  @override
  String get comfortHighContrast => 'High contrast';

  @override
  String get comfortHighContrastHint => 'Darker text and stronger outlines';

  @override
  String get comfortReadAloud => 'Read screens aloud';

  @override
  String get comfortReadAloudHint => 'Tap the speaker on any screen to hear it';

  @override
  String get comfortReduceMotion => 'Reduce motion';

  @override
  String get comfortReduceMotionHint => 'No animations, only messages';

  @override
  String get comfortDarkMode => 'Dark mode';

  @override
  String get comfortDarkModeHint => 'Easier on the eyes at night';

  @override
  String get comfortLanguage => 'Language';

  @override
  String get comfortLanguageSystem => 'Phone setting';

  @override
  String get comfortLanguageEnglish => 'English';

  @override
  String get comfortLanguageFrench => 'Français';
}
