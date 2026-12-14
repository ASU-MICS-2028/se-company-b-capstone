import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Nkenten AutoCare'**
  String get appTitle;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @comfortButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Comfort settings'**
  String get comfortButtonLabel;

  /// No description provided for @comfortSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Make the app comfortable'**
  String get comfortSheetTitle;

  /// No description provided for @comfortSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Change these any time in Account.'**
  String get comfortSheetSubtitle;

  /// No description provided for @comfortLargerText.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get comfortLargerText;

  /// No description provided for @comfortLargerTextHint.
  ///
  /// In en, this message translates to:
  /// **'Makes every word bigger'**
  String get comfortLargerTextHint;

  /// No description provided for @comfortHighContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get comfortHighContrast;

  /// No description provided for @comfortHighContrastHint.
  ///
  /// In en, this message translates to:
  /// **'Darker text and stronger outlines'**
  String get comfortHighContrastHint;

  /// No description provided for @comfortReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read screens aloud'**
  String get comfortReadAloud;

  /// No description provided for @comfortReadAloudHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the speaker on any screen to hear it'**
  String get comfortReadAloudHint;

  /// No description provided for @comfortReduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get comfortReduceMotion;

  /// No description provided for @comfortReduceMotionHint.
  ///
  /// In en, this message translates to:
  /// **'No animations, only messages'**
  String get comfortReduceMotionHint;

  /// No description provided for @comfortDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get comfortDarkMode;

  /// No description provided for @comfortDarkModeHint.
  ///
  /// In en, this message translates to:
  /// **'Easier on the eyes at night'**
  String get comfortDarkModeHint;

  /// No description provided for @comfortLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get comfortLanguage;

  /// No description provided for @comfortLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone setting'**
  String get comfortLanguageSystem;

  /// No description provided for @comfortLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get comfortLanguageEnglish;

  /// No description provided for @comfortLanguageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get comfortLanguageFrench;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
