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

  /// No description provided for @commonDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String commonDays(int count);

  /// No description provided for @serviceTileEngineOilAndFilter.
  ///
  /// In en, this message translates to:
  /// **'Oil and filter'**
  String get serviceTileEngineOilAndFilter;

  /// No description provided for @serviceHistoryEngineOilAndFilter.
  ///
  /// In en, this message translates to:
  /// **'Engine oil and filter'**
  String get serviceHistoryEngineOilAndFilter;

  /// No description provided for @serviceTyreRotation.
  ///
  /// In en, this message translates to:
  /// **'Tyre rotation'**
  String get serviceTyreRotation;

  /// No description provided for @serviceBrakeInspection.
  ///
  /// In en, this message translates to:
  /// **'Brake inspection'**
  String get serviceBrakeInspection;

  /// No description provided for @serviceCabinAirFilter.
  ///
  /// In en, this message translates to:
  /// **'Cabin air filter'**
  String get serviceCabinAirFilter;

  /// No description provided for @serviceEngineAirFilter.
  ///
  /// In en, this message translates to:
  /// **'Engine air filter'**
  String get serviceEngineAirFilter;

  /// No description provided for @serviceBrakeFluid.
  ///
  /// In en, this message translates to:
  /// **'Brake fluid'**
  String get serviceBrakeFluid;

  /// No description provided for @serviceTileEngineOil.
  ///
  /// In en, this message translates to:
  /// **'Engine oil only'**
  String get serviceTileEngineOil;

  /// No description provided for @serviceHistoryEngineOil.
  ///
  /// In en, this message translates to:
  /// **'Engine oil'**
  String get serviceHistoryEngineOil;

  /// No description provided for @serviceOther.
  ///
  /// In en, this message translates to:
  /// **'Other service'**
  String get serviceOther;

  /// No description provided for @reminderStateOk.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get reminderStateOk;

  /// No description provided for @reminderStateApproaching.
  ///
  /// In en, this message translates to:
  /// **'Approaching'**
  String get reminderStateApproaching;

  /// No description provided for @reminderStateOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get reminderStateOverdue;

  /// No description provided for @reminderStateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get reminderStateUnknown;

  /// No description provided for @powertrainPetrol.
  ///
  /// In en, this message translates to:
  /// **'Petrol'**
  String get powertrainPetrol;

  /// No description provided for @powertrainDiesel.
  ///
  /// In en, this message translates to:
  /// **'Diesel'**
  String get powertrainDiesel;

  /// No description provided for @powertrainHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get powertrainHybrid;

  /// No description provided for @powertrainPlugInHybrid.
  ///
  /// In en, this message translates to:
  /// **'Plug-in hybrid'**
  String get powertrainPlugInHybrid;

  /// No description provided for @powertrainElectric.
  ///
  /// In en, this message translates to:
  /// **'Electric'**
  String get powertrainElectric;

  /// No description provided for @bodyStyleSedan.
  ///
  /// In en, this message translates to:
  /// **'Sedan'**
  String get bodyStyleSedan;

  /// No description provided for @bodyStyleHatchback.
  ///
  /// In en, this message translates to:
  /// **'Hatchback'**
  String get bodyStyleHatchback;

  /// No description provided for @bodyStyleSuv.
  ///
  /// In en, this message translates to:
  /// **'SUV'**
  String get bodyStyleSuv;

  /// No description provided for @bodyStyleOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get bodyStyleOther;

  /// No description provided for @commonDontKnow.
  ///
  /// In en, this message translates to:
  /// **'I don\'t know'**
  String get commonDontKnow;

  /// No description provided for @sourceMarketUs.
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get sourceMarketUs;

  /// No description provided for @sourceMarketCa.
  ///
  /// In en, this message translates to:
  /// **'Canada'**
  String get sourceMarketCa;

  /// No description provided for @sourceMarketGh.
  ///
  /// In en, this message translates to:
  /// **'Ghana'**
  String get sourceMarketGh;

  /// No description provided for @sourceMarketOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get sourceMarketOther;

  /// No description provided for @drivingConditionNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal roads'**
  String get drivingConditionNormal;

  /// No description provided for @drivingConditionDusty.
  ///
  /// In en, this message translates to:
  /// **'Mostly dusty or dirt roads'**
  String get drivingConditionDusty;

  /// No description provided for @drivingConditionSpecialUse.
  ///
  /// In en, this message translates to:
  /// **'Heavy load or towing'**
  String get drivingConditionSpecialUse;

  /// No description provided for @vehicleTypeSedan.
  ///
  /// In en, this message translates to:
  /// **'{powertrain} sedan'**
  String vehicleTypeSedan(String powertrain);

  /// No description provided for @vehicleTypeHatchback.
  ///
  /// In en, this message translates to:
  /// **'{powertrain} hatchback'**
  String vehicleTypeHatchback(String powertrain);

  /// No description provided for @vehicleTypeSuv.
  ///
  /// In en, this message translates to:
  /// **'{powertrain} SUV'**
  String vehicleTypeSuv(String powertrain);

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach the server'**
  String get errorNetwork;

  /// No description provided for @errorAccountExistsEmail.
  ///
  /// In en, this message translates to:
  /// **'An account with this email exists'**
  String get errorAccountExistsEmail;

  /// No description provided for @errorAccountExistsPhone.
  ///
  /// In en, this message translates to:
  /// **'An account with this phone number exists'**
  String get errorAccountExistsPhone;

  /// No description provided for @errorCannotSnoozeOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue reminders can\'t be snoozed.'**
  String get errorCannotSnoozeOverdue;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have access to this'**
  String get errorForbidden;

  /// No description provided for @errorFutureDate.
  ///
  /// In en, this message translates to:
  /// **'The date can\'t be in the future.'**
  String get errorFutureDate;

  /// No description provided for @errorFutureReading.
  ///
  /// In en, this message translates to:
  /// **'Odometer reading cannot be in the future'**
  String get errorFutureReading;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email, phone number or password'**
  String get errorInvalidCredentials;

  /// No description provided for @errorNotAMinderVehicle.
  ///
  /// In en, this message translates to:
  /// **'This car doesn\'t use the Maintenance Minder.'**
  String get errorNotAMinderVehicle;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that.'**
  String get errorNotFound;

  /// No description provided for @errorSnoozeTooLong.
  ///
  /// In en, this message translates to:
  /// **'Snooze is limited to 30 days.'**
  String get errorSnoozeTooLong;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get errorUnauthorized;

  /// No description provided for @errorUnknownCatalogueId.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that car model.'**
  String get errorUnknownCatalogueId;

  /// No description provided for @errorUnsupportedService.
  ///
  /// In en, this message translates to:
  /// **'That service isn\'t supported yet.'**
  String get errorUnsupportedService;

  /// No description provided for @errorUnknownNeighbourhood.
  ///
  /// In en, this message translates to:
  /// **'We don\'t know that neighbourhood yet.'**
  String get errorUnknownNeighbourhood;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Check the details and try again.'**
  String get errorValidation;

  /// No description provided for @vehicleOdometerNotSet.
  ///
  /// In en, this message translates to:
  /// **'Odometer not set'**
  String get vehicleOdometerNotSet;

  /// No description provided for @odometerErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the odometer reading'**
  String get odometerErrorEmpty;

  /// No description provided for @odometerErrorNegative.
  ///
  /// In en, this message translates to:
  /// **'Odometer can\'t be negative'**
  String get odometerErrorNegative;

  /// No description provided for @odometerErrorRange.
  ///
  /// In en, this message translates to:
  /// **'Enter whole kilometres from 0 to 1,000,000'**
  String get odometerErrorRange;

  /// No description provided for @serviceLogOdometerErrorNegative.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 or more.'**
  String get serviceLogOdometerErrorNegative;

  /// No description provided for @serviceLogOdometerErrorWhole.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number in kilometres.'**
  String get serviceLogOdometerErrorWhole;

  /// No description provided for @serviceLogOdometerErrorRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between 0 and 1 000 000 km.'**
  String get serviceLogOdometerErrorRange;

  /// No description provided for @errorNoServiceSelected.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one service to continue.'**
  String get errorNoServiceSelected;

  /// No description provided for @errorMissingMakeModel.
  ///
  /// In en, this message translates to:
  /// **'Enter both make and model'**
  String get errorMissingMakeModel;

  /// No description provided for @errorYearOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Choose a model year from 1980 to {latest}'**
  String errorYearOutOfRange(String latest);

  /// No description provided for @errorSnoozeDateInPast.
  ///
  /// In en, this message translates to:
  /// **'Choose a future date.'**
  String get errorSnoozeDateInPast;

  /// No description provided for @errorMissingDashboardCode.
  ///
  /// In en, this message translates to:
  /// **'Enter a dashboard code.'**
  String get errorMissingDashboardCode;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get commonReview;

  /// No description provided for @statusScheduleUnknown.
  ///
  /// In en, this message translates to:
  /// **'Schedule unknown'**
  String get statusScheduleUnknown;

  /// No description provided for @tagAssessed.
  ///
  /// In en, this message translates to:
  /// **'Assessed by Nkenten'**
  String get tagAssessed;

  /// No description provided for @tagSelfReported.
  ///
  /// In en, this message translates to:
  /// **'Self-reported, not checked'**
  String get tagSelfReported;

  /// No description provided for @tagPending.
  ///
  /// In en, this message translates to:
  /// **'Assessment pending'**
  String get tagPending;

  /// No description provided for @tagDemo.
  ///
  /// In en, this message translates to:
  /// **'DEMO'**
  String get tagDemo;

  /// No description provided for @tagUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get tagUnavailable;

  /// No description provided for @tagSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get tagSuspended;

  /// No description provided for @navGarage.
  ///
  /// In en, this message translates to:
  /// **'Garage'**
  String get navGarage;

  /// No description provided for @navMechanics.
  ///
  /// In en, this message translates to:
  /// **'Mechanics'**
  String get navMechanics;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'Track servicing, get maintenance reminders, find assessed mechanics.'**
  String get homeTagline;

  /// No description provided for @syncNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved service needs your confirmation before it can sync.} other{{count} saved services need your confirmation.}}'**
  String syncNeedsAttention(int count);

  /// No description provided for @syncInProgress.
  ///
  /// In en, this message translates to:
  /// **'Syncing saved changes...'**
  String get syncInProgress;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service saved on your phone. It\'ll sync when you\'re back online.} other{{count} services saved on your phone. They\'ll sync when you\'re back online.}}'**
  String syncPending(int count);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @authCreateAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get authCreateAccountTitle;

  /// No description provided for @authSignupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We only ask for what we need.'**
  String get authSignupSubtitle;

  /// No description provided for @authLogIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get authLogIn;

  /// No description provided for @authYourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get authYourName;

  /// No description provided for @authEnterName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get authEnterName;

  /// No description provided for @authEmailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email or phone number'**
  String get authEmailOrPhone;

  /// No description provided for @authContactHelper.
  ///
  /// In en, this message translates to:
  /// **'e.g. 024 123 4567 or +233 24 123 4567'**
  String get authContactHelper;

  /// No description provided for @authEnterContact.
  ///
  /// In en, this message translates to:
  /// **'Enter an email or phone number'**
  String get authEnterContact;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get authInvalidEmail;

  /// No description provided for @authInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get authInvalidPhone;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get authPasswordHelper;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get authPasswordTooShort;

  /// No description provided for @authCreateAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccountButton;

  /// No description provided for @authAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'Already registered? '**
  String get authAlreadyRegistered;

  /// No description provided for @welcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your car\'s record, and a mechanic you can trust'**
  String get welcomeHeadline;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Know what\'s due and why. Find mechanics Nkenten has checked.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeGetStarted;

  /// No description provided for @accountComfortHeading.
  ///
  /// In en, this message translates to:
  /// **'COMFORT'**
  String get accountComfortHeading;

  /// No description provided for @accountDataHeading.
  ///
  /// In en, this message translates to:
  /// **'YOUR DATA'**
  String get accountDataHeading;

  /// No description provided for @accountWhatWeStore.
  ///
  /// In en, this message translates to:
  /// **'What we store'**
  String get accountWhatWeStore;

  /// No description provided for @accountWhatWeStoreBody.
  ///
  /// In en, this message translates to:
  /// **'We store your account details, cars, mileage, and service records so we can tell you what is due and why. Your location is only used while you search for nearby mechanics.'**
  String get accountWhatWeStoreBody;

  /// No description provided for @accountDeleteData.
  ///
  /// In en, this message translates to:
  /// **'Ask us to delete your data'**
  String get accountDeleteData;

  /// No description provided for @accountDeleteDataBody.
  ///
  /// In en, this message translates to:
  /// **'Deleting your data removes your account, cars, service records, and photos. Contact Nkenten support from your registered email or phone number to complete deletion.'**
  String get accountDeleteDataBody;

  /// No description provided for @accountLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get accountLogOut;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @accountWhatWeStoreSummary.
  ///
  /// In en, this message translates to:
  /// **'Your car records. Location only while searching.'**
  String get accountWhatWeStoreSummary;

  /// No description provided for @accountDeleteDataSummary.
  ///
  /// In en, this message translates to:
  /// **'Removes your account, photos and records'**
  String get accountDeleteDataSummary;

  /// No description provided for @accountCreatedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re in, {name}'**
  String accountCreatedTitle(String name);

  /// No description provided for @accountCreatedTitleNoName.
  ///
  /// In en, this message translates to:
  /// **'You\'re in, there'**
  String get accountCreatedTitleNoName;

  /// No description provided for @accountCreatedBody.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready. Next, add your car and we\'ll tell you what\'s due and why.'**
  String get accountCreatedBody;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @loginResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get loginResetTitle;

  /// No description provided for @loginResetBody.
  ///
  /// In en, this message translates to:
  /// **'Self-service password reset is coming soon. For help accessing your account, contact Nkenten support with the email or phone number you registered with.'**
  String get loginResetBody;

  /// No description provided for @commonGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get commonGotIt;

  /// No description provided for @loginWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginWelcomeBack;

  /// No description provided for @loginContactHint.
  ///
  /// In en, this message translates to:
  /// **'ama@example.com or 024 123 4567'**
  String get loginContactHint;

  /// No description provided for @loginEnterContact.
  ///
  /// In en, this message translates to:
  /// **'Enter your email or phone number'**
  String get loginEnterContact;

  /// No description provided for @loginEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get loginEnterPassword;

  /// No description provided for @loginForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get loginForgotPassword;

  /// No description provided for @loginNewHere.
  ///
  /// In en, this message translates to:
  /// **'New here? '**
  String get loginNewHere;

  /// No description provided for @loginMechanicNote.
  ///
  /// In en, this message translates to:
  /// **'Mechanic? Nkenten sets up your account. Use the link we texted you.'**
  String get loginMechanicNote;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @roleDriver.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get roleDriver;

  /// No description provided for @roleMechanic.
  ///
  /// In en, this message translates to:
  /// **'Mechanic'**
  String get roleMechanic;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;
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
