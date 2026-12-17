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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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
  /// **'We store your account details, cars, mileage and service records so we can tell you what is due and why. If you add a photo of your car, it is kept in private storage run for us by our hosting provider, and only you can see it. If Nkenten arranges a mechanic for you, we send you one text message when they accept. When you sign up or reset your password, we may send a one-time code to your phone by text message or to your email. When you send a garage a request, we tell the mechanic by text message and email, and when they accept or decline, we tell you by text message and by email if your account has one; the email goes through our email provider. Your location is only used while you search for nearby mechanics and is never stored. Messages, photos and engine recordings you send to the AutoCare assistant go to an AI service (Anthropic) to get an answer; we don\'t store them, and your name and email are not sent.'**
  String get accountWhatWeStoreBody;

  /// No description provided for @accountDeleteData.
  ///
  /// In en, this message translates to:
  /// **'Ask us to delete your data'**
  String get accountDeleteData;

  /// No description provided for @accountDeleteDataBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll remove your account, cars, photos and service history. This can\'t be undone.\n\nEnter your current password to confirm.'**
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
  /// **'Your car records and photos. Location only while searching.'**
  String get accountWhatWeStoreSummary;

  /// No description provided for @accountDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get accountDeletionTitle;

  /// No description provided for @accountDeletedBody.
  ///
  /// In en, this message translates to:
  /// **'We’ve deleted your account, cars and records. You’re now logged out.'**
  String get accountDeletedBody;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get accountDeleted;

  /// No description provided for @accountDeletionSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get accountDeletionSubmitting;

  /// No description provided for @accountDeletionImmediate.
  ///
  /// In en, this message translates to:
  /// **'Delete my data'**
  String get accountDeletionImmediate;

  /// No description provided for @accountDeletionWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password'**
  String get accountDeletionWrongPassword;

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
  /// **'Mechanic? Use the AutoCare Mechanic app. Nkenten sets up your account.'**
  String get loginMechanicNote;

  /// No description provided for @loginInviteLead.
  ///
  /// In en, this message translates to:
  /// **'First time here? '**
  String get loginInviteLead;

  /// No description provided for @loginMechanicCodeLink.
  ///
  /// In en, this message translates to:
  /// **'Use the code Nkenten texted you.'**
  String get loginMechanicCodeLink;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your account'**
  String get inviteTitle;

  /// No description provided for @inviteBody.
  ///
  /// In en, this message translates to:
  /// **'Nkenten has set up your listing. Enter the sign-in code they texted you, then choose a password so you can update your availability.'**
  String get inviteBody;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign-in code'**
  String get inviteCodeLabel;

  /// No description provided for @inviteCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'From the text Nkenten sent you'**
  String get inviteCodeHelper;

  /// No description provided for @inviteCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from the text'**
  String get inviteCodeRequired;

  /// No description provided for @inviteNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get inviteNewPassword;

  /// No description provided for @inviteSubmit.
  ///
  /// In en, this message translates to:
  /// **'Set password and continue'**
  String get inviteSubmit;

  /// No description provided for @inviteWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Check the text from Nkenten and try again.'**
  String get inviteWrongCode;

  /// No description provided for @inviteExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired or was already used. Ask Nkenten for a new one.'**
  String get inviteExpired;

  /// No description provided for @inviteAccountExists.
  ///
  /// In en, this message translates to:
  /// **'This phone number already has an account. Log in instead.'**
  String get inviteAccountExists;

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

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// No description provided for @commonNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get commonNotYet;

  /// No description provided for @commonPercent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String commonPercent(int value);

  /// No description provided for @findAMechanic.
  ///
  /// In en, this message translates to:
  /// **'Find a mechanic'**
  String get findAMechanic;

  /// No description provided for @logAService.
  ///
  /// In en, this message translates to:
  /// **'Log a service'**
  String get logAService;

  /// No description provided for @vehicleRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String vehicleRemoveTitle(String name);

  /// No description provided for @vehicleRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the car, its odometer history, and logged services from your garage.'**
  String get vehicleRemoveBody;

  /// No description provided for @vehicleLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load car details'**
  String get vehicleLoadError;

  /// No description provided for @vehicleScheduleSupported.
  ///
  /// In en, this message translates to:
  /// **'Schedule supported'**
  String get vehicleScheduleSupported;

  /// No description provided for @vehicleCarDetails.
  ///
  /// In en, this message translates to:
  /// **'Car details'**
  String get vehicleCarDetails;

  /// No description provided for @vehicleEditDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit car details'**
  String get vehicleEditDetails;

  /// No description provided for @vehicleTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get vehicleTabOverview;

  /// No description provided for @vehicleTabReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get vehicleTabReminders;

  /// No description provided for @vehicleTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get vehicleTabHistory;

  /// No description provided for @vehicleRemindersLimited.
  ///
  /// In en, this message translates to:
  /// **'Reminders limited'**
  String get vehicleRemindersLimited;

  /// No description provided for @vehicleRemindersSupported.
  ///
  /// In en, this message translates to:
  /// **'Reminders supported'**
  String get vehicleRemindersSupported;

  /// No description provided for @vehicleConfirmManualForCar.
  ///
  /// In en, this message translates to:
  /// **'Confirm your details match your owner\'s manual to turn on reminders for this car.'**
  String get vehicleConfirmManualForCar;

  /// No description provided for @vehicleNoVerifiedSchedule.
  ///
  /// In en, this message translates to:
  /// **'We don\'t have a verified maintenance schedule for this car yet, so we won\'t guess intervals. Check your owner\'s manual or ask a mechanic.'**
  String get vehicleNoVerifiedSchedule;

  /// No description provided for @vehicleConfirmManualButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm owner\'s manual'**
  String get vehicleConfirmManualButton;

  /// No description provided for @vehicleNoServicesYet.
  ///
  /// In en, this message translates to:
  /// **'No services logged yet. Log your last service so we know what\'s due.'**
  String get vehicleNoServicesYet;

  /// No description provided for @vehicleMakeAndModel.
  ///
  /// In en, this message translates to:
  /// **'Make & model'**
  String get vehicleMakeAndModel;

  /// No description provided for @vehicleModelYear.
  ///
  /// In en, this message translates to:
  /// **'Model year'**
  String get vehicleModelYear;

  /// No description provided for @vehicleEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get vehicleEngine;

  /// No description provided for @vehicleBodyStyle.
  ///
  /// In en, this message translates to:
  /// **'Body style'**
  String get vehicleBodyStyle;

  /// No description provided for @vehicleFirstSoldIn.
  ///
  /// In en, this message translates to:
  /// **'First sold in'**
  String get vehicleFirstSoldIn;

  /// No description provided for @vehicleDrivingConditions.
  ///
  /// In en, this message translates to:
  /// **'Driving conditions'**
  String get vehicleDrivingConditions;

  /// No description provided for @vehicleOdometer.
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get vehicleOdometer;

  /// No description provided for @vehicleScheduleSource.
  ///
  /// In en, this message translates to:
  /// **'Schedule source'**
  String get vehicleScheduleSource;

  /// No description provided for @vehicleManualEntry.
  ///
  /// In en, this message translates to:
  /// **'Manual entry (reminders limited)'**
  String get vehicleManualEntry;

  /// No description provided for @vehicleCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Catalogue {id}'**
  String vehicleCatalogue(String id);

  /// No description provided for @vehicleManualConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Owner\'s manual confirmed'**
  String get vehicleManualConfirmed;

  /// No description provided for @vehicleRemoveCar.
  ///
  /// In en, this message translates to:
  /// **'Remove car'**
  String get vehicleRemoveCar;

  /// No description provided for @vehicleNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname (optional)'**
  String get vehicleNickname;

  /// No description provided for @vehicleNicknameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Family Corolla'**
  String get vehicleNicknameHint;

  /// No description provided for @vehicleManualCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I\'ve checked these details match my owner\'s manual'**
  String get vehicleManualCheckbox;

  /// No description provided for @vehicleSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get vehicleSaveChanges;

  /// No description provided for @addWhichCar.
  ///
  /// In en, this message translates to:
  /// **'Which car is it?'**
  String get addWhichCar;

  /// No description provided for @vehicleMake.
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get vehicleMake;

  /// No description provided for @vehicleModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get vehicleModel;

  /// No description provided for @addMakeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Nissan'**
  String get addMakeHint;

  /// No description provided for @addModelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Almera'**
  String get addModelHint;

  /// No description provided for @addChooseMake.
  ///
  /// In en, this message translates to:
  /// **'Choose make'**
  String get addChooseMake;

  /// No description provided for @addChooseModel.
  ///
  /// In en, this message translates to:
  /// **'Choose model'**
  String get addChooseModel;

  /// No description provided for @addChooseYear.
  ///
  /// In en, this message translates to:
  /// **'Choose year'**
  String get addChooseYear;

  /// No description provided for @addChooseListed.
  ///
  /// In en, this message translates to:
  /// **'Choose from listed cars'**
  String get addChooseListed;

  /// No description provided for @addNotListed.
  ///
  /// In en, this message translates to:
  /// **'My car isn\'t listed'**
  String get addNotListed;

  /// No description provided for @addWhereSold.
  ///
  /// In en, this message translates to:
  /// **'Where was it first sold?'**
  String get addWhereSold;

  /// No description provided for @addWhereSoldBody.
  ///
  /// In en, this message translates to:
  /// **'Schedules depend on this. Many cars in Ghana were first sold in the US or Canada. The sticker in the driver\'s door often says.'**
  String get addWhereSoldBody;

  /// No description provided for @addEngineAndBody.
  ///
  /// In en, this message translates to:
  /// **'Engine and body'**
  String get addEngineAndBody;

  /// No description provided for @addEngineBodyHelper.
  ///
  /// In en, this message translates to:
  /// **'Not sure? Choose \"I don\'t know\". We\'ll show \"Schedule unknown\" rather than guess.'**
  String get addEngineBodyHelper;

  /// No description provided for @addHowFar.
  ///
  /// In en, this message translates to:
  /// **'How far has it driven?'**
  String get addHowFar;

  /// No description provided for @addOdometerKm.
  ///
  /// In en, this message translates to:
  /// **'Odometer (km)'**
  String get addOdometerKm;

  /// No description provided for @addOdometerHelper.
  ///
  /// In en, this message translates to:
  /// **'The total on your dashboard, not the trip meter'**
  String get addOdometerHelper;

  /// No description provided for @addWhereFind.
  ///
  /// In en, this message translates to:
  /// **'Where do I find this?'**
  String get addWhereFind;

  /// No description provided for @addPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a photo of your car'**
  String get addPhotoTitle;

  /// No description provided for @addPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Optional. Only you can see it. Try to keep number plates and people out of the picture. Until you add one, we show an illustration of a similar car.'**
  String get addPhotoBody;

  /// No description provided for @photoSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Only you can see it. It helps you tell your cars apart.'**
  String get photoSheetBody;

  /// No description provided for @photoTake.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoTake;

  /// No description provided for @photoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose from your photos'**
  String get photoChoose;

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your car is saved, but the photo didn\'t upload. We show an illustration for now.'**
  String get photoUploadFailed;

  /// No description provided for @vehiclePhotoOf.
  ///
  /// In en, this message translates to:
  /// **'Photo of {vehicle}'**
  String vehiclePhotoOf(String vehicle);

  /// No description provided for @addTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take or choose a photo'**
  String get addTakePhoto;

  /// No description provided for @addSkipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get addSkipForNow;

  /// No description provided for @addFindingOdometer.
  ///
  /// In en, this message translates to:
  /// **'Finding your odometer'**
  String get addFindingOdometer;

  /// No description provided for @addOdometerHelpBody.
  ///
  /// In en, this message translates to:
  /// **'1. Turn the ignition on and look at the instrument cluster behind the steering wheel.\n\n2. Look for the total distance labelled ODO (not TRIP A or TRIP B, which reset).\n\n3. If your US-import car shows miles (mi), multiply by 1.61 to enter kilometres (for example, 30,000 mi ≈ 48,300 km).'**
  String get addOdometerHelpBody;

  /// No description provided for @addACar.
  ///
  /// In en, this message translates to:
  /// **'Add a car'**
  String get addACar;

  /// No description provided for @addStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 4'**
  String addStepOf(int step);

  /// No description provided for @addStandBack.
  ///
  /// In en, this message translates to:
  /// **'Stand back so the whole car fits'**
  String get addStandBack;

  /// No description provided for @addIllustration.
  ///
  /// In en, this message translates to:
  /// **'Illustration of a similar car'**
  String get addIllustration;

  /// No description provided for @addCarAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String addCarAdded(String name);

  /// No description provided for @addFollowingGuide.
  ///
  /// In en, this message translates to:
  /// **'Following {make}\'s guide for this car.'**
  String addFollowingGuide(String make);

  /// No description provided for @addConfirmManual.
  ///
  /// In en, this message translates to:
  /// **'Confirm your details match your owner\'s manual to turn on reminders.'**
  String get addConfirmManual;

  /// No description provided for @addNoVerifiedSchedule.
  ///
  /// In en, this message translates to:
  /// **'No verified schedule, so reminders are limited.'**
  String get addNoVerifiedSchedule;

  /// No description provided for @addWhichGuide.
  ///
  /// In en, this message translates to:
  /// **'Which guide?'**
  String get addWhichGuide;

  /// No description provided for @addWhatStillWorks.
  ///
  /// In en, this message translates to:
  /// **'What still works?'**
  String get addWhatStillWorks;

  /// No description provided for @addWhichGuideBody.
  ///
  /// In en, this message translates to:
  /// **'We use the official {make} {model} maintenance schedule (catalogue {catalogue}) and show the exact source on every reminder.'**
  String addWhichGuideBody(String make, String model, String catalogue);

  /// No description provided for @addCatalogueVerified.
  ///
  /// In en, this message translates to:
  /// **'verified'**
  String get addCatalogueVerified;

  /// No description provided for @addConfirmLaterBody.
  ///
  /// In en, this message translates to:
  /// **'Open Car details → Edit any time to confirm your owner\'s manual and enable reminders. Until then, you can still log services and find mechanics Nkenten has assessed.'**
  String get addConfirmLaterBody;

  /// No description provided for @addStillWorksBody.
  ///
  /// In en, this message translates to:
  /// **'You can still record every service, keep your odometer history in one place, and find mechanics Nkenten has assessed.'**
  String get addStillWorksBody;

  /// No description provided for @addOneMoreThing.
  ///
  /// In en, this message translates to:
  /// **'One more thing'**
  String get addOneMoreThing;

  /// No description provided for @addLogLastServiceBody.
  ///
  /// In en, this message translates to:
  /// **'Log your last service so we know what\'s due.'**
  String get addLogLastServiceBody;

  /// No description provided for @addLogLastService.
  ///
  /// In en, this message translates to:
  /// **'Log your last service'**
  String get addLogLastService;

  /// No description provided for @addGoToGarage.
  ///
  /// In en, this message translates to:
  /// **'Go to garage'**
  String get addGoToGarage;

  /// No description provided for @garageYourGarage.
  ///
  /// In en, this message translates to:
  /// **'Your garage'**
  String get garageYourGarage;

  /// No description provided for @garageAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add another car'**
  String get garageAddAnother;

  /// No description provided for @garageHi.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}'**
  String garageHi(String name);

  /// No description provided for @garageAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first car'**
  String get garageAddFirst;

  /// No description provided for @garageAddFirstBody.
  ///
  /// In en, this message translates to:
  /// **'Get reminders that say why a service is due.'**
  String get garageAddFirstBody;

  /// No description provided for @garageOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String garageOverdueCount(int count);

  /// No description provided for @garageApproachingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} approaching'**
  String garageApproachingCount(int count);

  /// No description provided for @commonOr.
  ///
  /// In en, this message translates to:
  /// **' or '**
  String get commonOr;

  /// No description provided for @commonSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on your phone. It\'ll sync when you\'re back online.'**
  String get commonSavedOffline;

  /// No description provided for @reminderSnoozedUntil.
  ///
  /// In en, this message translates to:
  /// **'Snoozed until {date}.'**
  String reminderSnoozedUntil(String date);

  /// No description provided for @reminderDueNowParts.
  ///
  /// In en, this message translates to:
  /// **'Due now ({parts}).'**
  String reminderDueNowParts(String parts);

  /// No description provided for @reminderDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now.'**
  String get reminderDueNow;

  /// No description provided for @reminderDueBy.
  ///
  /// In en, this message translates to:
  /// **'Due by {parts}.'**
  String reminderDueBy(String parts);

  /// No description provided for @reminderSnoozedBanner.
  ///
  /// In en, this message translates to:
  /// **'Snoozed until {date}. Back sooner if overdue.'**
  String reminderSnoozedBanner(String date);

  /// No description provided for @reminderSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {title}'**
  String reminderSource(String title);

  /// No description provided for @reminderEveryKm.
  ///
  /// In en, this message translates to:
  /// **'every {km} km'**
  String reminderEveryKm(String km);

  /// No description provided for @reminderEveryMonths.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{every month} other{every {months} months}}'**
  String reminderEveryMonths(int months);

  /// No description provided for @reminderSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule: {parts}.'**
  String reminderSchedule(String parts);

  /// No description provided for @reminderLastServiceAt.
  ///
  /// In en, this message translates to:
  /// **'Last service: {date} at {km} km.'**
  String reminderLastServiceAt(String date, String km);

  /// No description provided for @reminderLastService.
  ///
  /// In en, this message translates to:
  /// **'Last service: {date}.'**
  String reminderLastService(String date);

  /// No description provided for @reminderWhyDue.
  ///
  /// In en, this message translates to:
  /// **'Why is this due?'**
  String get reminderWhyDue;

  /// No description provided for @reminderCalculatedFrom.
  ///
  /// In en, this message translates to:
  /// **'Calculated from your verified maintenance schedule and logged service history.'**
  String get reminderCalculatedFrom;

  /// No description provided for @reminderMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get reminderMarkDone;

  /// No description provided for @reminderChangeSnooze.
  ///
  /// In en, this message translates to:
  /// **'Change snooze'**
  String get reminderChangeSnooze;

  /// No description provided for @reminderSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get reminderSnooze;

  /// No description provided for @reminderCannotSnoozeHelp.
  ///
  /// In en, this message translates to:
  /// **'Overdue reminders can\'t be snoozed. Find a mechanic, or mark it done if it\'s been done.'**
  String get reminderCannotSnoozeHelp;

  /// No description provided for @remindersOdometerSaved.
  ///
  /// In en, this message translates to:
  /// **'Odometer saved. Reminders updated.'**
  String get remindersOdometerSaved;

  /// No description provided for @remindersCodeReported.
  ///
  /// In en, this message translates to:
  /// **'Dashboard code {code} reported.'**
  String remindersCodeReported(String code);

  /// No description provided for @remindersLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load reminders.'**
  String get remindersLoadError;

  /// No description provided for @remindersOdometerStale.
  ///
  /// In en, this message translates to:
  /// **'Your odometer reading is over 30 days old.'**
  String get remindersOdometerStale;

  /// No description provided for @remindersUpdateOdometer.
  ///
  /// In en, this message translates to:
  /// **'Update odometer'**
  String get remindersUpdateOdometer;

  /// No description provided for @remindersThingsNeedDoing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing needs doing} other{{count} things need doing}}'**
  String remindersThingsNeedDoing(int count);

  /// No description provided for @remindersAllUpToDate.
  ///
  /// In en, this message translates to:
  /// **'All up to date'**
  String get remindersAllUpToDate;

  /// No description provided for @remindersComingUp.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get remindersComingUp;

  /// No description provided for @remindersNoVerifiedSchedule.
  ///
  /// In en, this message translates to:
  /// **'No verified schedule for this car.'**
  String get remindersNoVerifiedSchedule;

  /// No description provided for @remindersWhatCanIDo.
  ///
  /// In en, this message translates to:
  /// **'What can I do?'**
  String get remindersWhatCanIDo;

  /// No description provided for @remindersConfirmToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Check your owner\'s manual and confirm your car details to unlock verified reminders. You can still log services and find mechanics Nkenten has assessed.'**
  String get remindersConfirmToUnlock;

  /// No description provided for @remindersNoGuessing.
  ///
  /// In en, this message translates to:
  /// **'We don\'t guess intervals when we don\'t have a verified schedule for your car. Check your owner\'s manual, keep logging services here, or ask a mechanic Nkenten has assessed.'**
  String get remindersNoGuessing;

  /// No description provided for @remindersRowSnoozed.
  ///
  /// In en, this message translates to:
  /// **'{state} · snoozed until {date}'**
  String remindersRowSnoozed(String state, String date);

  /// No description provided for @remindersRowUpdateOdometer.
  ///
  /// In en, this message translates to:
  /// **'{state} · update odometer'**
  String remindersRowUpdateOdometer(String state);

  /// No description provided for @remindersRowDueBy.
  ///
  /// In en, this message translates to:
  /// **'{state} · due by {date}'**
  String remindersRowDueBy(String state, String date);

  /// No description provided for @remindersRowDueAt.
  ///
  /// In en, this message translates to:
  /// **'{state} · due at {km} km'**
  String remindersRowDueAt(String state, String km);

  /// No description provided for @remindersUpToDateHeading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 is up to date} other{{count} more are fine}}'**
  String remindersUpToDateHeading(int count);

  /// No description provided for @remindersDashboardFirst.
  ///
  /// In en, this message translates to:
  /// **'Your dashboard comes first'**
  String get remindersDashboardFirst;

  /// No description provided for @remindersDashboardSooner.
  ///
  /// In en, this message translates to:
  /// **'Your dashboard may ask for a service sooner.'**
  String get remindersDashboardSooner;

  /// No description provided for @remindersCode.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String remindersCode(String code);

  /// No description provided for @remindersReportCode.
  ///
  /// In en, this message translates to:
  /// **'Report a dashboard code'**
  String get remindersReportCode;

  /// No description provided for @snoozeOneWeek.
  ///
  /// In en, this message translates to:
  /// **'For 1 week'**
  String get snoozeOneWeek;

  /// No description provided for @snoozeTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'For 2 weeks'**
  String get snoozeTwoWeeks;

  /// No description provided for @snoozeOneMonth.
  ///
  /// In en, this message translates to:
  /// **'For 1 month'**
  String get snoozeOneMonth;

  /// No description provided for @snoozeTitle.
  ///
  /// In en, this message translates to:
  /// **'Snooze this reminder'**
  String get snoozeTitle;

  /// No description provided for @snoozeBody.
  ///
  /// In en, this message translates to:
  /// **'It comes back on the date you pick. If it becomes overdue first, it comes back straight away.'**
  String get snoozeBody;

  /// No description provided for @snoozeUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String snoozeUntil(String date);

  /// No description provided for @odometerEnterCurrent.
  ///
  /// In en, this message translates to:
  /// **'Enter your current odometer reading.'**
  String get odometerEnterCurrent;

  /// No description provided for @odometerWhereToFind.
  ///
  /// In en, this message translates to:
  /// **'Where to find your odometer'**
  String get odometerWhereToFind;

  /// No description provided for @odometerWhereToFindBody.
  ///
  /// In en, this message translates to:
  /// **'Look at the total kilometres on your dashboard behind the steering wheel — usually marked ODO (not Trip A or Trip B). Enter the whole number without decimals.'**
  String get odometerWhereToFindBody;

  /// No description provided for @odometerLastReading.
  ///
  /// In en, this message translates to:
  /// **'Last reading: {km} km'**
  String odometerLastReading(String km);

  /// No description provided for @odometerLastReadingOn.
  ///
  /// In en, this message translates to:
  /// **'Last reading: {km} km on {date}'**
  String odometerLastReadingOn(String km, String date);

  /// No description provided for @odometerEnterTotal.
  ///
  /// In en, this message translates to:
  /// **'Enter the total kilometres shown on your dashboard.'**
  String get odometerEnterTotal;

  /// No description provided for @odometerReadingToday.
  ///
  /// In en, this message translates to:
  /// **'Reading today (km)'**
  String get odometerReadingToday;

  /// No description provided for @odometerMuchHigher.
  ///
  /// In en, this message translates to:
  /// **'This mileage is much higher than your previous reading. Is it correct?'**
  String get odometerMuchHigher;

  /// No description provided for @odometerLower.
  ///
  /// In en, this message translates to:
  /// **'This mileage is lower than your previous reading. Is it correct?'**
  String get odometerLower;

  /// No description provided for @odometerYesRight.
  ///
  /// In en, this message translates to:
  /// **'Yes, {km} km is right'**
  String odometerYesRight(String km);

  /// No description provided for @odometerSaveReading.
  ///
  /// In en, this message translates to:
  /// **'Save reading'**
  String get odometerSaveReading;

  /// No description provided for @minderReportCode.
  ///
  /// In en, this message translates to:
  /// **'Report code'**
  String get minderReportCode;

  /// No description provided for @minderReportCodeValue.
  ///
  /// In en, this message translates to:
  /// **'Report code {code}'**
  String minderReportCodeValue(String code);

  /// No description provided for @minderEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the dashboard code shown on your car.'**
  String get minderEnterCode;

  /// No description provided for @minderWhichCode.
  ///
  /// In en, this message translates to:
  /// **'Which code is on your dashboard?'**
  String get minderWhichCode;

  /// No description provided for @minderWhichCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the code shown with the spanner symbol. The matching reminder becomes due now.'**
  String get minderWhichCodeBody;

  /// No description provided for @minderCode7Hint.
  ///
  /// In en, this message translates to:
  /// **'Replace brake fluid'**
  String get minderCode7Hint;

  /// No description provided for @minderCodeAHint.
  ///
  /// In en, this message translates to:
  /// **'Replace engine oil'**
  String get minderCodeAHint;

  /// No description provided for @minderCode2Hint.
  ///
  /// In en, this message translates to:
  /// **'Replace engine and cabin air filters'**
  String get minderCode2Hint;

  /// No description provided for @minderAnotherCode.
  ///
  /// In en, this message translates to:
  /// **'Another code'**
  String get minderAnotherCode;

  /// No description provided for @minderAnotherCodeHint.
  ///
  /// In en, this message translates to:
  /// **'We\'ll note it. Check your manual for its meaning.'**
  String get minderAnotherCodeHint;

  /// No description provided for @minderDashboardCode.
  ///
  /// In en, this message translates to:
  /// **'Dashboard code'**
  String get minderDashboardCode;

  /// No description provided for @minderCodeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 0 or B1'**
  String get minderCodeHint;

  /// No description provided for @commonYesIsRight.
  ///
  /// In en, this message translates to:
  /// **'Yes, {value} is right'**
  String commonYesIsRight(String value);

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @commonNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// No description provided for @commonNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure'**
  String get commonNotSure;

  /// No description provided for @logDateOfService.
  ///
  /// In en, this message translates to:
  /// **'Date of service'**
  String get logDateOfService;

  /// No description provided for @logSavedOil.
  ///
  /// In en, this message translates to:
  /// **'Service saved. Engine oil is up to date.'**
  String get logSavedOil;

  /// No description provided for @logSavedOne.
  ///
  /// In en, this message translates to:
  /// **'Service saved. {service} logged.'**
  String logSavedOne(String service);

  /// No description provided for @logSaved.
  ///
  /// In en, this message translates to:
  /// **'Service saved.'**
  String get logSaved;

  /// No description provided for @logWhatWasDone.
  ///
  /// In en, this message translates to:
  /// **'What was done?'**
  String get logWhatWasDone;

  /// No description provided for @logPickEverything.
  ///
  /// In en, this message translates to:
  /// **'Pick everything on the receipt.'**
  String get logPickEverything;

  /// No description provided for @logFewerServices.
  ///
  /// In en, this message translates to:
  /// **'Fewer services'**
  String get logFewerServices;

  /// No description provided for @logMoreServices.
  ///
  /// In en, this message translates to:
  /// **'More services'**
  String get logMoreServices;

  /// No description provided for @logWhenDone.
  ///
  /// In en, this message translates to:
  /// **'When was it done?'**
  String get logWhenDone;

  /// No description provided for @logDateOnReceipt.
  ///
  /// In en, this message translates to:
  /// **'The date on the receipt'**
  String get logDateOnReceipt;

  /// No description provided for @logMuchHigher.
  ///
  /// In en, this message translates to:
  /// **'Much higher than your last reading'**
  String get logMuchHigher;

  /// No description provided for @logLower.
  ///
  /// In en, this message translates to:
  /// **'Lower than your last reading'**
  String get logLower;

  /// No description provided for @logOptionalLastReading.
  ///
  /// In en, this message translates to:
  /// **'Optional. Last reading: {km} km'**
  String logOptionalLastReading(String km);

  /// No description provided for @logOptionalLastReadingOn.
  ///
  /// In en, this message translates to:
  /// **'Optional. Last reading: {km} km on {date}'**
  String logOptionalLastReadingOn(String km, String date);

  /// No description provided for @logOptionalEnterKm.
  ///
  /// In en, this message translates to:
  /// **'Optional. Enter whole kilometres from your dashboard.'**
  String get logOptionalEnterKm;

  /// No description provided for @logWhatOdometerSaid.
  ///
  /// In en, this message translates to:
  /// **'What did the odometer say?'**
  String get logWhatOdometerSaid;

  /// No description provided for @logOdometerAtService.
  ///
  /// In en, this message translates to:
  /// **'Odometer at the service (km)'**
  String get logOdometerAtService;

  /// No description provided for @logChangeReading.
  ///
  /// In en, this message translates to:
  /// **'Change the reading'**
  String get logChangeReading;

  /// No description provided for @logSkipDontKnow.
  ///
  /// In en, this message translates to:
  /// **'Skip, I don\'t know'**
  String get logSkipDontKnow;

  /// No description provided for @logOneLastQuestion.
  ///
  /// In en, this message translates to:
  /// **'One last question'**
  String get logOneLastQuestion;

  /// No description provided for @logCheckAndSave.
  ///
  /// In en, this message translates to:
  /// **'Check and save'**
  String get logCheckAndSave;

  /// No description provided for @logOilGradeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Was the oil the grade in your owner\'s manual?'**
  String get logOilGradeQuestion;

  /// No description provided for @logReviewDetails.
  ///
  /// In en, this message translates to:
  /// **'Review your service details before saving.'**
  String get logReviewDetails;

  /// No description provided for @logOilYesHint.
  ///
  /// In en, this message translates to:
  /// **'Reminders use the normal interval'**
  String get logOilYesHint;

  /// No description provided for @logOilNoHint.
  ///
  /// In en, this message translates to:
  /// **'We won\'t use the normal oil interval. Check your manual for when to change it next.'**
  String get logOilNoHint;

  /// No description provided for @logOilNotSureHint.
  ///
  /// In en, this message translates to:
  /// **'We won\'t use the normal oil interval. We\'ll ask you to check your manual.'**
  String get logOilNotSureHint;

  /// No description provided for @logYoureSaving.
  ///
  /// In en, this message translates to:
  /// **'YOU\'RE SAVING'**
  String get logYoureSaving;

  /// No description provided for @logNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get logNotes;

  /// No description provided for @logNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Garage name or parts used'**
  String get logNotesHint;

  /// No description provided for @logSaveService.
  ///
  /// In en, this message translates to:
  /// **'Save service'**
  String get logSaveService;

  /// No description provided for @logYourLastReading.
  ///
  /// In en, this message translates to:
  /// **'your last reading'**
  String get logYourLastReading;

  /// No description provided for @logIsMuchHigher.
  ///
  /// In en, this message translates to:
  /// **'{entered} is much higher than {latest}'**
  String logIsMuchHigher(String entered, String latest);

  /// No description provided for @logIsLower.
  ///
  /// In en, this message translates to:
  /// **'{entered} is lower than {latest}'**
  String logIsLower(String entered, String latest);

  /// No description provided for @logLastReadingShort.
  ///
  /// In en, this message translates to:
  /// **'Last reading: {km}.'**
  String logLastReadingShort(String km);

  /// No description provided for @logLastReadingShortOn.
  ///
  /// In en, this message translates to:
  /// **'Last reading: {km} on {date}.'**
  String logLastReadingShortOn(String km, String date);

  /// No description provided for @logDoubleCheck.
  ///
  /// In en, this message translates to:
  /// **'Double-check this reading before saving.'**
  String get logDoubleCheck;

  /// No description provided for @logService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get logService;

  /// No description provided for @logOilUpToDateRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Engine oil is up to date. Your reminders have been refreshed.'**
  String get logOilUpToDateRefreshed;

  /// No description provided for @logHistoryUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your service history and reminders have been updated.'**
  String get logHistoryUpdated;

  /// No description provided for @logServiceLogged.
  ///
  /// In en, this message translates to:
  /// **'Service logged'**
  String get logServiceLogged;

  /// No description provided for @historyChangeOdometer.
  ///
  /// In en, this message translates to:
  /// **'Change odometer reading'**
  String get historyChangeOdometer;

  /// No description provided for @historyEnterRightReading.
  ///
  /// In en, this message translates to:
  /// **'Enter the right odometer reading (km) for {service}.'**
  String historyEnterRightReading(String service);

  /// No description provided for @historySaveAndSync.
  ///
  /// In en, this message translates to:
  /// **'Save & sync'**
  String get historySaveAndSync;

  /// No description provided for @historyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load service history.'**
  String get historyLoadError;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No services logged yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Your past oil changes, tyre rotations, and inspections will show here newest first.'**
  String get historyEmptyBody;

  /// No description provided for @historySyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing saved services...'**
  String get historySyncing;

  /// No description provided for @historyHeading.
  ///
  /// In en, this message translates to:
  /// **'SERVICE HISTORY'**
  String get historyHeading;

  /// No description provided for @historyWaitingToSync.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get historyWaitingToSync;

  /// No description provided for @historyThisReading.
  ///
  /// In en, this message translates to:
  /// **'this reading'**
  String get historyThisReading;

  /// No description provided for @historyNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention · {service}'**
  String historyNeedsAttention(String service);

  /// No description provided for @historyNeedsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'This saved reading needs your confirmation before syncing.'**
  String get historyNeedsConfirmation;

  /// No description provided for @historyChangeReading.
  ///
  /// In en, this message translates to:
  /// **'Change reading'**
  String get historyChangeReading;

  /// No description provided for @historyDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get historyDiscard;

  /// No description provided for @mechDistance.
  ///
  /// In en, this message translates to:
  /// **'{place} · about {km} km'**
  String mechDistance(String place, String km);

  /// No description provided for @mechJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get mechJustNow;

  /// No description provided for @mechMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String mechMinutesAgo(int minutes);

  /// No description provided for @mechHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours} h ago'**
  String mechHoursAgo(int hours);

  /// No description provided for @mechDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String mechDaysAgo(int days);

  /// No description provided for @mechAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get mechAvailable;

  /// No description provided for @mechBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get mechBusy;

  /// No description provided for @mechUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get mechUnavailable;

  /// No description provided for @mechAvailabilityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Availability unknown'**
  String get mechAvailabilityUnknown;

  /// No description provided for @mechUnknownLastReport.
  ///
  /// In en, this message translates to:
  /// **'Availability unknown · last report {ago}'**
  String mechUnknownLastReport(String ago);

  /// No description provided for @mechReported.
  ///
  /// In en, this message translates to:
  /// **'{status} · reported {ago}'**
  String mechReported(String status, String ago);

  /// No description provided for @mechNotChecked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} not checked for {service}}}'**
  String mechNotChecked(int count, String service);

  /// No description provided for @mechServiceArea.
  ///
  /// In en, this message translates to:
  /// **'{place} · works within {km} km'**
  String mechServiceArea(String place, String km);

  /// No description provided for @mechProfileAgo.
  ///
  /// In en, this message translates to:
  /// **'{status} · {ago} (not an arrival time)'**
  String mechProfileAgo(String status, String ago);

  /// No description provided for @mechUnknownCallFirst.
  ///
  /// In en, this message translates to:
  /// **'Availability unknown. Call before you go.'**
  String get mechUnknownCallFirst;

  /// No description provided for @mechAssessedBy.
  ///
  /// In en, this message translates to:
  /// **'Assessed {date} by a Nkenten assessor.'**
  String mechAssessedBy(String date);

  /// No description provided for @mechMoreSkills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more skill, not checked} other{{count} more skills, not checked}}'**
  String mechMoreSkills(int count);

  /// No description provided for @errorLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off on your phone. Type your neighbourhood instead.'**
  String get errorLocationOff;

  /// No description provided for @errorLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Nkenten can\'t use your location. Type your neighbourhood instead.'**
  String get errorLocationDenied;

  /// No description provided for @errorLocationBlocked.
  ///
  /// In en, this message translates to:
  /// **'Location is blocked for Nkenten in your phone settings. Type your neighbourhood instead.'**
  String get errorLocationBlocked;

  /// No description provided for @errorLocationNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find your location. Type your neighbourhood instead.'**
  String get errorLocationNotFound;

  /// No description provided for @commonHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get commonHide;

  /// No description provided for @commonShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get commonShow;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get commonNotNow;

  /// Action on the banner shown when a push notification arrives while the app is open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get pushOpen;

  /// No description provided for @mechYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get mechYou;

  /// No description provided for @mechNearWithin.
  ///
  /// In en, this message translates to:
  /// **'Near {origin} · within {km} km'**
  String mechNearWithin(String origin, String km);

  /// No description provided for @mechSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get mechSearching;

  /// No description provided for @mechUnknownNeighbourhood.
  ///
  /// In en, this message translates to:
  /// **'We don\'t cover {place} yet. Did you mean one of these?'**
  String mechUnknownNeighbourhood(String place);

  /// No description provided for @mechBestMatch.
  ///
  /// In en, this message translates to:
  /// **'BEST MATCH'**
  String get mechBestMatch;

  /// No description provided for @mechOtherOptions.
  ///
  /// In en, this message translates to:
  /// **'OTHER OPTIONS'**
  String get mechOtherOptions;

  /// No description provided for @mechNoAssessedHere.
  ///
  /// In en, this message translates to:
  /// **'No assessed mechanics here yet'**
  String get mechNoAssessedHere;

  /// No description provided for @mechAllUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Mechanics nearby are currently unavailable'**
  String get mechAllUnavailableTitle;

  /// No description provided for @mechChangeSearch.
  ///
  /// In en, this message translates to:
  /// **'Change service or area'**
  String get mechChangeSearch;

  /// No description provided for @mechNoneWithin.
  ///
  /// In en, this message translates to:
  /// **'No checked mechanic within {km} km of {origin}.'**
  String mechNoneWithin(String km, String origin);

  /// No description provided for @mechSearchWithinKm.
  ///
  /// In en, this message translates to:
  /// **'Search within {km} km'**
  String mechSearchWithinKm(String km);

  /// No description provided for @mechAllUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Checked mechanics nearby reported they are unavailable.'**
  String get mechAllUnavailableBody;

  /// No description provided for @mechIncludeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Include unavailable'**
  String get mechIncludeUnavailable;

  /// No description provided for @mechWidest.
  ///
  /// In en, this message translates to:
  /// **'40 km is the widest search.'**
  String get mechWidest;

  /// No description provided for @mechNotCheckedForHeading.
  ///
  /// In en, this message translates to:
  /// **'NOT CHECKED FOR {service}'**
  String mechNotCheckedForHeading(String service);

  /// No description provided for @mechSkillsNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Nkenten hasn\'t checked these skills.'**
  String get mechSkillsNotChecked;

  /// No description provided for @mechLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading mechanic…'**
  String get mechLoading;

  /// No description provided for @mechBackToResults.
  ///
  /// In en, this message translates to:
  /// **'Back to results'**
  String get mechBackToResults;

  /// No description provided for @mechCheckedByNkentenHeading.
  ///
  /// In en, this message translates to:
  /// **'CHECKED BY NKENTEN'**
  String get mechCheckedByNkentenHeading;

  /// No description provided for @mechSkillsNotCheckedYet.
  ///
  /// In en, this message translates to:
  /// **'Nkenten hasn\'t checked this mechanic\'s skills yet.'**
  String get mechSkillsNotCheckedYet;

  /// No description provided for @mechChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get mechChecked;

  /// No description provided for @mechNotCheckedYet.
  ///
  /// In en, this message translates to:
  /// **'Not checked by Nkenten yet'**
  String get mechNotCheckedYet;

  /// No description provided for @mechListingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This listing isn\'t available'**
  String get mechListingUnavailable;

  /// No description provided for @mechUnderReview.
  ///
  /// In en, this message translates to:
  /// **'It may be under review. Pick another mechanic.'**
  String get mechUnderReview;

  /// No description provided for @mechMechanic.
  ///
  /// In en, this message translates to:
  /// **'Mechanic'**
  String get mechMechanic;

  /// No description provided for @mechLoadingServices.
  ///
  /// In en, this message translates to:
  /// **'Loading services…'**
  String get mechLoadingServices;

  /// No description provided for @mechServicesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load services.'**
  String get mechServicesLoadError;

  /// No description provided for @mechWeList.
  ///
  /// In en, this message translates to:
  /// **'We list mechanics whose skills Nkenten has checked in person.'**
  String get mechWeList;

  /// No description provided for @mechSearchWithin.
  ///
  /// In en, this message translates to:
  /// **'Search within'**
  String get mechSearchWithin;

  /// No description provided for @mechSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get mechSearch;

  /// No description provided for @mechFindingLocation.
  ///
  /// In en, this message translates to:
  /// **'Finding your location…'**
  String get mechFindingLocation;

  /// No description provided for @mechUseMyLocationInstead.
  ///
  /// In en, this message translates to:
  /// **'Use my location instead'**
  String get mechUseMyLocationInstead;

  /// No description provided for @mechNotCheckedByNkenten.
  ///
  /// In en, this message translates to:
  /// **'Not checked by Nkenten'**
  String get mechNotCheckedByNkenten;

  /// No description provided for @mechDemoContact.
  ///
  /// In en, this message translates to:
  /// **'Demo garage, made up for testing. In the live app this opens your phone to call. A call is for questions only. It does not book a service.'**
  String get mechDemoContact;

  /// No description provided for @mechRequestService.
  ///
  /// In en, this message translates to:
  /// **'Request service'**
  String get mechRequestService;

  /// No description provided for @mechCallGarage.
  ///
  /// In en, this message translates to:
  /// **'Call the garage'**
  String get mechCallGarage;

  /// No description provided for @mechCallName.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String mechCallName(String name);

  /// No description provided for @mechRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request {service}?'**
  String mechRequestTitle(String service);

  /// No description provided for @mechRequestBody.
  ///
  /// In en, this message translates to:
  /// **'{name} gets your request and accepts or declines it. You can follow it in My requests.'**
  String mechRequestBody(String name);

  /// No description provided for @mechSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get mechSendRequest;

  /// No description provided for @mechRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get mechRequestSent;

  /// No description provided for @mechRequestSentBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will accept or decline. You will see the answer in My requests.'**
  String mechRequestSentBody(String name);

  /// No description provided for @mechBackToMechanics.
  ///
  /// In en, this message translates to:
  /// **'Back to Mechanics'**
  String get mechBackToMechanics;

  /// No description provided for @mechRequestPending.
  ///
  /// In en, this message translates to:
  /// **'You already sent this garage a request. You will see its answer in My requests.'**
  String get mechRequestPending;

  /// No description provided for @mechRequestPaused.
  ///
  /// In en, this message translates to:
  /// **'This garage isn\'t taking requests right now. Pick another mechanic.'**
  String get mechRequestPaused;

  /// No description provided for @mechRequestDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve sent 3 requests today. Please try again tomorrow.'**
  String get mechRequestDailyLimit;

  /// No description provided for @mechNoContactDetails.
  ///
  /// In en, this message translates to:
  /// **'Contact details for this garage aren\'t in the app yet.'**
  String get mechNoContactDetails;

  /// No description provided for @mechLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Use your location for this search?'**
  String get mechLocationTitle;

  /// No description provided for @mechLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Used once for this search. Never saved or shared.'**
  String get mechLocationBody;

  /// No description provided for @mechUseMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get mechUseMyLocation;

  /// No description provided for @mechNeighbourhood.
  ///
  /// In en, this message translates to:
  /// **'Neighbourhood'**
  String get mechNeighbourhood;

  /// No description provided for @mechNeighbourhoodHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Osu'**
  String get mechNeighbourhoodHint;

  /// No description provided for @mechWhatDoYouNeed.
  ///
  /// In en, this message translates to:
  /// **'What do you need?'**
  String get mechWhatDoYouNeed;

  /// No description provided for @mechWhatDoYouNeedValue.
  ///
  /// In en, this message translates to:
  /// **'What do you need? {value}'**
  String mechWhatDoYouNeedValue(String value);

  /// No description provided for @mechNotSearchableYet.
  ///
  /// In en, this message translates to:
  /// **'Not available to search yet'**
  String get mechNotSearchableYet;

  /// No description provided for @mechChooseService.
  ///
  /// In en, this message translates to:
  /// **'Choose a service'**
  String get mechChooseService;

  /// No description provided for @commonOdometerHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 53 400'**
  String get commonOdometerHint;

  /// No description provided for @addYearHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2016'**
  String get addYearHint;

  /// No description provided for @mlOverline.
  ///
  /// In en, this message translates to:
  /// **'MY LISTING'**
  String get mlOverline;

  /// No description provided for @mlRightNow.
  ///
  /// In en, this message translates to:
  /// **'Right now I am…'**
  String get mlRightNow;

  /// No description provided for @mlAvailableHint.
  ///
  /// In en, this message translates to:
  /// **'Can take a job today'**
  String get mlAvailableHint;

  /// No description provided for @mlBusyHint.
  ///
  /// In en, this message translates to:
  /// **'Taking bookings for later'**
  String get mlBusyHint;

  /// No description provided for @mlUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden from search'**
  String get mlUnavailableHint;

  /// No description provided for @mlUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update availability'**
  String get mlUpdate;

  /// No description provided for @mlLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated {when}. After 24 hours drivers see \"Availability unknown\".'**
  String mlLastUpdated(String when);

  /// No description provided for @mlLastUpdatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Last updated just now.'**
  String get mlLastUpdatedJustNow;

  /// No description provided for @mlNeverReported.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t set your availability yet, so drivers see \"Availability unknown\".'**
  String get mlNeverReported;

  /// No description provided for @mlSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Drivers now see \"{status} · reported just now\".'**
  String mlSaved(String status);

  /// No description provided for @mlPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused while Nkenten reviews a complaint. Drivers can\'t find you for now.'**
  String get mlPaused;

  /// No description provided for @mlPausedReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String mlPausedReason(String reason);

  /// No description provided for @mlPausedFooter.
  ///
  /// In en, this message translates to:
  /// **'Nkenten will contact you to hear your side.'**
  String get mlPausedFooter;

  /// No description provided for @mlPhoneShared.
  ///
  /// In en, this message translates to:
  /// **'Drivers you accept will see this account\'s phone number.'**
  String get mlPhoneShared;

  /// No description provided for @mlNoListing.
  ///
  /// In en, this message translates to:
  /// **'No listing is linked to this account yet. Please contact Nkenten.'**
  String get mlNoListing;

  /// No description provided for @errorListingPaused.
  ///
  /// In en, this message translates to:
  /// **'Your listing is paused, so you can\'t change your availability.'**
  String get errorListingPaused;

  /// My listing (M1): shown while the listing is unpublished, until Nkenten assesses a first service (H6).
  ///
  /// In en, this message translates to:
  /// **'Drivers can\'t find you yet. Your listing appears in search once Nkenten has checked one of your services.'**
  String get mlNotPublished;

  /// Account: credit line required by the Storyset illustrations licence.
  ///
  /// In en, this message translates to:
  /// **'Illustrations by Storyset (storyset.com)'**
  String get accountIllustrationCredit;

  /// No description provided for @assistantFabLabel.
  ///
  /// In en, this message translates to:
  /// **'Ask AutoCare assistant'**
  String get assistantFabLabel;

  /// No description provided for @assistantTitle.
  ///
  /// In en, this message translates to:
  /// **'AutoCare assistant'**
  String get assistantTitle;

  /// No description provided for @assistantGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m your AutoCare assistant. Tell me what\'s wrong with your car, record the engine sound, or snap a photo of a warning light or part, and I\'ll help you figure it out.'**
  String get assistantGreeting;

  /// No description provided for @assistantSuggestNoise.
  ///
  /// In en, this message translates to:
  /// **'Strange engine noise'**
  String get assistantSuggestNoise;

  /// No description provided for @assistantSuggestWarningLight.
  ///
  /// In en, this message translates to:
  /// **'Warning light on'**
  String get assistantSuggestWarningLight;

  /// No description provided for @assistantSuggestNoStart.
  ///
  /// In en, this message translates to:
  /// **'Car won\'t start'**
  String get assistantSuggestNoStart;

  /// No description provided for @assistantInputHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem'**
  String get assistantInputHint;

  /// No description provided for @assistantSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get assistantSend;

  /// No description provided for @assistantRecord.
  ///
  /// In en, this message translates to:
  /// **'Record engine sound'**
  String get assistantRecord;

  /// No description provided for @assistantStopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get assistantStopRecording;

  /// No description provided for @assistantRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording {elapsed} / {max}'**
  String assistantRecording(String elapsed, String max);

  /// No description provided for @assistantAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get assistantAddPhoto;

  /// No description provided for @assistantTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get assistantTakePhoto;

  /// No description provided for @assistantChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get assistantChoosePhoto;

  /// No description provided for @assistantEngineSound.
  ///
  /// In en, this message translates to:
  /// **'Engine sound · {duration}'**
  String assistantEngineSound(String duration);

  /// No description provided for @assistantPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get assistantPhoto;

  /// No description provided for @assistantRemoveAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get assistantRemoveAttachment;

  /// No description provided for @assistantTyping.
  ///
  /// In en, this message translates to:
  /// **'AutoCare is thinking…'**
  String get assistantTyping;

  /// No description provided for @assistantSoundMatch.
  ///
  /// In en, this message translates to:
  /// **'Sound match'**
  String get assistantSoundMatch;

  /// No description provided for @assistantOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection, then tap Retry.'**
  String get assistantOffline;

  /// No description provided for @assistantTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too big to send. Try a shorter recording or another photo.'**
  String get assistantTooLarge;

  /// No description provided for @assistantUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The assistant isn\'t available right now. Please try again in a few minutes.'**
  String get assistantUnavailable;

  /// No description provided for @assistantAttachmentMissing.
  ///
  /// In en, this message translates to:
  /// **'The recording or photo is no longer on the phone. Please add it again.'**
  String get assistantAttachmentMissing;

  /// No description provided for @assistantMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access for AutoCare in Settings to record the engine sound.'**
  String get assistantMicDenied;

  /// No description provided for @assistantPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera or photos. Check AutoCare\'s permissions in Settings.'**
  String get assistantPhotoFailed;

  /// No description provided for @assistantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Car trouble help, any time'**
  String get assistantSubtitle;

  /// No description provided for @assistantWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s going on with your car?'**
  String get assistantWelcomeTitle;

  /// No description provided for @assistantUrgencyStop.
  ///
  /// In en, this message translates to:
  /// **'Stop driving now'**
  String get assistantUrgencyStop;

  /// No description provided for @assistantUrgencySoon.
  ///
  /// In en, this message translates to:
  /// **'See a mechanic soon'**
  String get assistantUrgencySoon;

  /// No description provided for @assistantNotInspection.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a mechanic\'s inspection.'**
  String get assistantNotInspection;

  /// No description provided for @assistantDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached today\'s limit of 30 assistant messages. Please try again tomorrow.'**
  String get assistantDailyLimit;

  /// No description provided for @assistantMediaNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos and recordings go to an AI service'**
  String get assistantMediaNoticeTitle;

  /// No description provided for @assistantMediaNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'To answer, AutoCare sends your photo or engine recording, with your message, to an AI service (Anthropic). We don\'t keep them on our servers, and your name and email are not sent.'**
  String get assistantMediaNoticeBody;

  /// No description provided for @assistantFindMechanic.
  ///
  /// In en, this message translates to:
  /// **'Find a mechanic'**
  String get assistantFindMechanic;

  /// No description provided for @assistantRecordingHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone near the engine'**
  String get assistantRecordingHint;

  /// No description provided for @assistantQuickReplies.
  ///
  /// In en, this message translates to:
  /// **'Quick replies'**
  String get assistantQuickReplies;

  /// No description provided for @assistantHistory.
  ///
  /// In en, this message translates to:
  /// **'Past chats'**
  String get assistantHistory;

  /// No description provided for @assistantHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your chats are kept here, on this phone only.'**
  String get assistantHistoryEmpty;

  /// No description provided for @assistantEndChat.
  ///
  /// In en, this message translates to:
  /// **'End chat'**
  String get assistantEndChat;

  /// No description provided for @assistantChatEnded.
  ///
  /// In en, this message translates to:
  /// **'Chat ended. Find it in Past chats.'**
  String get assistantChatEnded;

  /// No description provided for @assistantOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get assistantOpenNow;

  /// No description provided for @assistantDeleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get assistantDeleteChat;

  /// No description provided for @assistantUseMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get assistantUseMyLocation;

  /// No description provided for @assistantTypeNeighbourhood.
  ///
  /// In en, this message translates to:
  /// **'Or type your neighbourhood, like Osu.'**
  String get assistantTypeNeighbourhood;

  /// No description provided for @assistantLocationShared.
  ///
  /// In en, this message translates to:
  /// **'Location shared for this message'**
  String get assistantLocationShared;

  /// No description provided for @assistantMechanicsFound.
  ///
  /// In en, this message translates to:
  /// **'Mechanics found'**
  String get assistantMechanicsFound;

  /// Under a mechanic the assistant found, when a Nkenten assessor checked them for the service searched. service is lower case, e.g. 'brake inspection and repair'.
  ///
  /// In en, this message translates to:
  /// **'Checked for {service}'**
  String assistantCheckedFor(String service);

  /// Mechanic tab bar: the Requests tab (M4).
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get mrNavRequests;

  /// Mechanic tab bar: the My listing tab (M1).
  ///
  /// In en, this message translates to:
  /// **'My listing'**
  String get mrNavListing;

  /// Mechanic tab bar: what a screen reader says for the Requests tab when it has a badge with the number of pending requests.
  ///
  /// In en, this message translates to:
  /// **'Requests, {count} new'**
  String mrNavRequestsBadge(int count);

  /// Mechanic app: snackbar shown on any tab when a new job request arrives while the app is open.
  ///
  /// In en, this message translates to:
  /// **'New request: {title} near {area}'**
  String mrNewRequestBanner(String title, String area);

  /// Mechanic app: action on the new-request snackbar that opens the Requests tab.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get mrNewRequestView;

  /// Requests (M4): page title.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get mrTitle;

  /// Requests (M4): under the title.
  ///
  /// In en, this message translates to:
  /// **'Jobs from drivers near you'**
  String get mrSubtitle;

  /// Requests (M4): section header for pending requests.
  ///
  /// In en, this message translates to:
  /// **'NEW · {count}'**
  String mrNewCount(int count);

  /// Requests (M5): section header for accepted requests.
  ///
  /// In en, this message translates to:
  /// **'ACCEPTED'**
  String get mrAcceptedHeader;

  /// Request card: area and distance, for a driver's request.
  ///
  /// In en, this message translates to:
  /// **'{place} · {km} km away'**
  String mrAway(String place, String km);

  /// Request card: area and distance, for a job Nkenten assigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned by Nkenten · {place} · {km} km'**
  String mrAssigned(String place, String km);

  /// Request card: a Nkenten job without a known distance.
  ///
  /// In en, this message translates to:
  /// **'Assigned by Nkenten · {place}'**
  String mrAssignedNoDistance(String place);

  /// Request card: received less than a minute ago.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get mrAgeNow;

  /// Request card: received this many minutes ago.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String mrAgeMinutes(int minutes);

  /// Request card: received this many hours ago.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String mrAgeHours(int hours);

  /// Request card: received this many days ago.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String mrAgeDays(int days);

  /// Request card: opens the details (M4e).
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get mrDetails;

  /// Request card: closes the details.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get mrHideDetails;

  /// Request details: the driver's car.
  ///
  /// In en, this message translates to:
  /// **'Car: {car}'**
  String mrCar(String car);

  /// Request details: the driver's note, quoted.
  ///
  /// In en, this message translates to:
  /// **'Note: \"{note}\"'**
  String mrNote(String note);

  /// Request details (M4e): before accepting.
  ///
  /// In en, this message translates to:
  /// **'Their number is shared once you accept.'**
  String get mrNumberAfterAccept;

  /// Accepted request (M5): the driver's name and number.
  ///
  /// In en, this message translates to:
  /// **'Driver: {name} · {phone}'**
  String mrDriver(String name, String phone);

  /// Accepted request: the driver's name when there is no number (demo).
  ///
  /// In en, this message translates to:
  /// **'Driver: {name}'**
  String mrDriverNoPhone(String name);

  /// Request card: decline button (opens M6).
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get mrDecline;

  /// Request card: accept button (M5).
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get mrAccept;

  /// Accepted request (M5): opens the phone app.
  ///
  /// In en, this message translates to:
  /// **'Call driver'**
  String get mrCallDriver;

  /// Snackbar after accepting (M5).
  ///
  /// In en, this message translates to:
  /// **'Accepted. Call {name} to confirm.'**
  String mrAcceptedNotice(String name);

  /// Snackbar after accepting, when the driver's name is missing.
  ///
  /// In en, this message translates to:
  /// **'Accepted. Call the driver to confirm.'**
  String get mrAcceptedNoticeNoName;

  /// Snackbar after declining (M6).
  ///
  /// In en, this message translates to:
  /// **'Job declined.'**
  String get mrDeclinedNotice;

  /// Snackbar: 409 request_closed.
  ///
  /// In en, this message translates to:
  /// **'This request was already answered. The list is now up to date.'**
  String get mrClosedNotice;

  /// Snackbar: 409 listing_paused (M3).
  ///
  /// In en, this message translates to:
  /// **'Your listing is paused, so you can\'t take requests for now.'**
  String get mrPausedNotice;

  /// Decline sheet (M6): title.
  ///
  /// In en, this message translates to:
  /// **'Decline this job?'**
  String get mrDeclineTitle;

  /// Decline sheet (M6): under the title.
  ///
  /// In en, this message translates to:
  /// **'Optional: tell us why. The driver isn\'t told.'**
  String get mrDeclineHint;

  /// Decline reason: too_far.
  ///
  /// In en, this message translates to:
  /// **'Too far'**
  String get mrReasonTooFar;

  /// Decline reason: busy.
  ///
  /// In en, this message translates to:
  /// **'Busy right now'**
  String get mrReasonBusy;

  /// Decline reason: not_my_job.
  ///
  /// In en, this message translates to:
  /// **'Not a job I do'**
  String get mrReasonNotMyJob;

  /// Decline sheet (M6): confirm button.
  ///
  /// In en, this message translates to:
  /// **'Decline job'**
  String get mrDeclineJob;

  /// No requests (M7): title.
  ///
  /// In en, this message translates to:
  /// **'No requests right now'**
  String get mrEmptyTitle;

  /// No requests (M7): body.
  ///
  /// In en, this message translates to:
  /// **'Keep your availability up to date so drivers can find you.'**
  String get mrEmptyBody;

  /// No description provided for @mrNoDriverPhone.
  ///
  /// In en, this message translates to:
  /// **'This driver didn\'t add a phone number, so there is no number to call.'**
  String get mrNoDriverPhone;

  /// Call driver on a demo request (D-007).
  ///
  /// In en, this message translates to:
  /// **'Demo request, made up for testing. In the live app this would call the driver. No call is made.'**
  String get mrDemoCall;

  /// Call driver: the dialer could not be opened.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the phone app. The number is {phone}.'**
  String mrCallFailed(String phone);

  /// The mechanic app's title (task switcher).
  ///
  /// In en, this message translates to:
  /// **'Nkenten AutoCare Mechanic'**
  String get appTitleMechanic;

  /// A mechanic signed in to the driver app.
  ///
  /// In en, this message translates to:
  /// **'This app is for drivers'**
  String get wrongAppMechanicTitle;

  /// No description provided for @wrongAppMechanicBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re signed in as a mechanic. Your requests and listing are in the AutoCare Mechanic app.'**
  String get wrongAppMechanicBody;

  /// A driver signed in to the mechanic app.
  ///
  /// In en, this message translates to:
  /// **'This app is for mechanics'**
  String get wrongAppDriverTitle;

  /// No description provided for @wrongAppDriverBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re signed in as a driver. Your cars and reminders are in the AutoCare app.'**
  String get wrongAppDriverBody;

  /// Screen listing the driver's service requests and their answers.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get myRequestsTitle;

  /// No description provided for @myRequestsView.
  ///
  /// In en, this message translates to:
  /// **'View my requests'**
  String get myRequestsView;

  /// Account row that opens My requests.
  ///
  /// In en, this message translates to:
  /// **'See which garages have answered'**
  String get myRequestsAccountSubtitle;

  /// No description provided for @myRequestsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get myRequestsEmptyTitle;

  /// No description provided for @myRequestsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Find a mechanic and tap Request service. Their answer shows here.'**
  String get myRequestsEmptyBody;

  /// No description provided for @myRequestsFind.
  ///
  /// In en, this message translates to:
  /// **'Find a mechanic'**
  String get myRequestsFind;

  /// No description provided for @myRequestsSent.
  ///
  /// In en, this message translates to:
  /// **'{service} · sent {date}'**
  String myRequestsSent(String service, String date);

  /// No description provided for @myRequestsPendingBody.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to accept or decline.'**
  String myRequestsPendingBody(String name);

  /// No description provided for @myRequestsAcceptedBody.
  ///
  /// In en, this message translates to:
  /// **'{name} accepted and will call you.'**
  String myRequestsAcceptedBody(String name);

  /// No description provided for @myRequestsDeclinedBody.
  ///
  /// In en, this message translates to:
  /// **'This garage can\'t take it. Try another mechanic.'**
  String get myRequestsDeclinedBody;

  /// No description provided for @myRequestsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get myRequestsCancel;

  /// No description provided for @myRequestsCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get myRequestsCancelTitle;

  /// No description provided for @myRequestsCancelBody.
  ///
  /// In en, this message translates to:
  /// **'{name} won\'t see it any more. You can ask again later.'**
  String myRequestsCancelBody(String name);

  /// Cancel dialog: don't cancel the request.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get myRequestsKeep;

  /// Snackbar after cancelling.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled'**
  String get myRequestsCancelled;

  /// Request status tag.
  ///
  /// In en, this message translates to:
  /// **'Waiting for reply'**
  String get requestStatusPending;

  /// Request status tag.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get requestStatusAccepted;

  /// Request status tag.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get requestStatusDeclined;

  /// Request status tag: the driver cancelled it.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get requestStatusCancelled;

  /// 409 request_closed.
  ///
  /// In en, this message translates to:
  /// **'This request already has an answer.'**
  String get errorRequestClosed;

  /// Snackbar: 409 request_cancelled.
  ///
  /// In en, this message translates to:
  /// **'The driver cancelled this request. The list is now up to date.'**
  String get mrCancelledNotice;

  /// Garage request card: other requests still waiting for an answer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 more waiting} other{+{count} more waiting}}'**
  String garageRequestsMore(int count);

  /// Garage: label over the open service request card.
  ///
  /// In en, this message translates to:
  /// **'YOUR SERVICE REQUEST'**
  String get garageRequestSection;

  /// A8/A9: label of the 6-digit code field.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get authCodeLabel;

  /// A8/A9: the code field is not 6 digits.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get authCodeEnterSix;

  /// A8/A9: wrong code, tries left unknown.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right.'**
  String get authCodeWrong;

  /// A8/A9: wrong code, with the tries left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{That code isn\'t right. 1 try left.} other{That code isn\'t right. {count} tries left.}}'**
  String authCodeWrongTriesLeft(int count);

  /// A8/A9: the code is older than 10 minutes.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Tap \"Send a new code\".'**
  String get authCodeExpired;

  /// A8/A9: resend button once the wait is over.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get authResendCode;

  /// A8/A9: resend button while the 60 s wait counts down.
  ///
  /// In en, this message translates to:
  /// **'Send a new code in {seconds}s'**
  String authResendCodeIn(int seconds);

  /// A8 Confirm it's you: title.
  ///
  /// In en, this message translates to:
  /// **'Confirm it’s you'**
  String get verifyTitle;

  /// A8: where the code went, a masked phone or email, or verifySentToFallback.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {where}. It expires in 10 minutes.'**
  String verifySentTo(String where);

  /// A8: used in verifySentTo when the contact can't be loaded.
  ///
  /// In en, this message translates to:
  /// **'the phone number or email you signed up with'**
  String get verifySentToFallback;

  /// A8: after a resend.
  ///
  /// In en, this message translates to:
  /// **'New code sent to {where}.'**
  String verifyNewCodeSent(String where);

  /// A8: submit button.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get verifyConfirm;

  /// A8: signs out to use another account.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get verifyOtherAccount;

  /// A9 Reset password: title.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get forgotTitle;

  /// A9 step 1: intro.
  ///
  /// In en, this message translates to:
  /// **'Enter the email or phone number you signed up with. We’ll send you a code.'**
  String get forgotIntro;

  /// A9 step 2: intro; {login} is what the user typed.
  ///
  /// In en, this message translates to:
  /// **'If an account uses {login}, we sent it a 6-digit code. It expires in 10 minutes.'**
  String forgotSent(String login);

  /// A9 step 1: the field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your email or phone number.'**
  String get forgotEnterLogin;

  /// A9 step 2: password too short.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters for the new password.'**
  String get forgotPasswordTooShort;

  /// A9 step 1: button.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get forgotSendCode;

  /// A9 step 2: password field label.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get forgotNewPassword;

  /// A9 step 2: button.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get forgotSetPassword;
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
