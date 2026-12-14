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

  @override
  String commonDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get serviceTileEngineOilAndFilter => 'Oil and filter';

  @override
  String get serviceHistoryEngineOilAndFilter => 'Engine oil and filter';

  @override
  String get serviceTyreRotation => 'Tyre rotation';

  @override
  String get serviceBrakeInspection => 'Brake inspection';

  @override
  String get serviceCabinAirFilter => 'Cabin air filter';

  @override
  String get serviceEngineAirFilter => 'Engine air filter';

  @override
  String get serviceBrakeFluid => 'Brake fluid';

  @override
  String get serviceTileEngineOil => 'Engine oil only';

  @override
  String get serviceHistoryEngineOil => 'Engine oil';

  @override
  String get serviceOther => 'Other service';

  @override
  String get reminderStateOk => 'Up to date';

  @override
  String get reminderStateApproaching => 'Approaching';

  @override
  String get reminderStateOverdue => 'Overdue';

  @override
  String get reminderStateUnknown => 'Unknown';

  @override
  String get powertrainPetrol => 'Petrol';

  @override
  String get powertrainDiesel => 'Diesel';

  @override
  String get powertrainHybrid => 'Hybrid';

  @override
  String get powertrainPlugInHybrid => 'Plug-in hybrid';

  @override
  String get powertrainElectric => 'Electric';

  @override
  String get bodyStyleSedan => 'Sedan';

  @override
  String get bodyStyleHatchback => 'Hatchback';

  @override
  String get bodyStyleSuv => 'SUV';

  @override
  String get bodyStyleOther => 'Other';

  @override
  String get commonDontKnow => 'I don\'t know';

  @override
  String get sourceMarketUs => 'United States';

  @override
  String get sourceMarketCa => 'Canada';

  @override
  String get sourceMarketGh => 'Ghana';

  @override
  String get sourceMarketOther => 'Other';

  @override
  String get drivingConditionNormal => 'Normal roads';

  @override
  String get drivingConditionDusty => 'Mostly dusty or dirt roads';

  @override
  String get drivingConditionSpecialUse => 'Heavy load or towing';

  @override
  String vehicleTypeSedan(String powertrain) {
    return '$powertrain sedan';
  }

  @override
  String vehicleTypeHatchback(String powertrain) {
    return '$powertrain hatchback';
  }

  @override
  String vehicleTypeSuv(String powertrain) {
    return '$powertrain SUV';
  }

  @override
  String get errorNetwork => 'Unable to reach the server';

  @override
  String get errorAccountExistsEmail => 'An account with this email exists';

  @override
  String get errorAccountExistsPhone =>
      'An account with this phone number exists';

  @override
  String get errorCannotSnoozeOverdue => 'Overdue reminders can\'t be snoozed.';

  @override
  String get errorForbidden => 'You don\'t have access to this';

  @override
  String get errorFutureDate => 'The date can\'t be in the future.';

  @override
  String get errorFutureReading => 'Odometer reading cannot be in the future';

  @override
  String get errorInvalidCredentials =>
      'Incorrect email, phone number or password';

  @override
  String get errorNotAMinderVehicle =>
      'This car doesn\'t use the Maintenance Minder.';

  @override
  String get errorNotFound => 'We couldn\'t find that.';

  @override
  String get errorSnoozeTooLong => 'Snooze is limited to 30 days.';

  @override
  String get errorUnauthorized => 'Sign in to continue';

  @override
  String get errorUnknownCatalogueId => 'We couldn\'t find that car model.';

  @override
  String get errorUnsupportedService => 'That service isn\'t supported yet.';

  @override
  String get errorUnknownNeighbourhood =>
      'We don\'t know that neighbourhood yet.';

  @override
  String get errorValidation => 'Check the details and try again.';

  @override
  String get vehicleOdometerNotSet => 'Odometer not set';

  @override
  String get odometerErrorEmpty => 'Enter the odometer reading';

  @override
  String get odometerErrorNegative => 'Odometer can\'t be negative';

  @override
  String get odometerErrorRange => 'Enter whole kilometres from 0 to 1,000,000';

  @override
  String get serviceLogOdometerErrorNegative => 'Enter 0 or more.';

  @override
  String get serviceLogOdometerErrorWhole =>
      'Enter a whole number in kilometres.';

  @override
  String get serviceLogOdometerErrorRange =>
      'Enter a number between 0 and 1 000 000 km.';

  @override
  String get errorNoServiceSelected => 'Pick at least one service to continue.';

  @override
  String get errorMissingMakeModel => 'Enter both make and model';

  @override
  String errorYearOutOfRange(String latest) {
    return 'Choose a model year from 1980 to $latest';
  }

  @override
  String get errorSnoozeDateInPast => 'Choose a future date.';

  @override
  String get errorMissingDashboardCode => 'Enter a dashboard code.';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonReview => 'Review';

  @override
  String get statusScheduleUnknown => 'Schedule unknown';

  @override
  String get tagAssessed => 'Assessed by Nkenten';

  @override
  String get tagSelfReported => 'Self-reported, not checked';

  @override
  String get tagPending => 'Assessment pending';

  @override
  String get tagDemo => 'DEMO';

  @override
  String get tagUnavailable => 'Unavailable';

  @override
  String get tagSuspended => 'Suspended';

  @override
  String get navGarage => 'Garage';

  @override
  String get navMechanics => 'Mechanics';

  @override
  String get navAccount => 'Account';

  @override
  String get homeTagline =>
      'Track servicing, get maintenance reminders, find assessed mechanics.';

  @override
  String syncNeedsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved services need your confirmation.',
      one: '1 saved service needs your confirmation before it can sync.',
    );
    return '$_temp0';
  }

  @override
  String get syncInProgress => 'Syncing saved changes...';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count services saved on your phone. They\'ll sync when you\'re back online.',
      one:
          '1 service saved on your phone. It\'ll sync when you\'re back online.',
    );
    return '$_temp0';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String get authCreateAccountTitle => 'Create an account';

  @override
  String get authSignupSubtitle => 'We only ask for what we need.';

  @override
  String get authLogIn => 'Log in';

  @override
  String get authYourName => 'Your name';

  @override
  String get authEnterName => 'Enter your name';

  @override
  String get authEmailOrPhone => 'Email or phone number';

  @override
  String get authContactHelper => 'e.g. 024 123 4567 or +233 24 123 4567';

  @override
  String get authEnterContact => 'Enter an email or phone number';

  @override
  String get authInvalidEmail => 'Enter a valid email address';

  @override
  String get authInvalidPhone => 'Enter a valid phone number';

  @override
  String get authPassword => 'Password';

  @override
  String get authPasswordHelper => 'At least 8 characters';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authPasswordTooShort => 'Password must be at least 8 characters';

  @override
  String get authCreateAccountButton => 'Create account';

  @override
  String get authAlreadyRegistered => 'Already registered? ';

  @override
  String get welcomeHeadline =>
      'Your car\'s record, and a mechanic you can trust';

  @override
  String get welcomeSubtitle =>
      'Know what\'s due and why. Find mechanics Nkenten has checked.';

  @override
  String get welcomeGetStarted => 'Get started';

  @override
  String get accountComfortHeading => 'COMFORT';

  @override
  String get accountDataHeading => 'YOUR DATA';

  @override
  String get accountWhatWeStore => 'What we store';

  @override
  String get accountWhatWeStoreBody =>
      'We store your account details, cars, mileage, and service records so we can tell you what is due and why. Your location is only used while you search for nearby mechanics.';

  @override
  String get accountDeleteData => 'Ask us to delete your data';

  @override
  String get accountDeleteDataBody =>
      'Deleting your data removes your account, cars, service records, and photos. Contact Nkenten support from your registered email or phone number to complete deletion.';

  @override
  String get accountLogOut => 'Log out';

  @override
  String get commonClose => 'Close';

  @override
  String get accountWhatWeStoreSummary =>
      'Your car records. Location only while searching.';

  @override
  String get accountDeleteDataSummary =>
      'Removes your account, photos and records';

  @override
  String accountCreatedTitle(String name) {
    return 'You\'re in, $name';
  }

  @override
  String get accountCreatedTitleNoName => 'You\'re in, there';

  @override
  String get accountCreatedBody =>
      'Your account is ready. Next, add your car and we\'ll tell you what\'s due and why.';

  @override
  String get commonContinue => 'Continue';

  @override
  String get loginResetTitle => 'Reset your password';

  @override
  String get loginResetBody =>
      'Self-service password reset is coming soon. For help accessing your account, contact Nkenten support with the email or phone number you registered with.';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get loginWelcomeBack => 'Welcome back';

  @override
  String get loginContactHint => 'ama@example.com or 024 123 4567';

  @override
  String get loginEnterContact => 'Enter your email or phone number';

  @override
  String get loginEnterPassword => 'Enter your password';

  @override
  String get loginForgotPassword => 'Forgot your password?';

  @override
  String get loginNewHere => 'New here? ';

  @override
  String get loginMechanicNote =>
      'Mechanic? Nkenten sets up your account. Use the link we texted you.';

  @override
  String get commonBack => 'Back';

  @override
  String get roleDriver => 'Driver';

  @override
  String get roleMechanic => 'Mechanic';

  @override
  String get roleAdmin => 'Admin';
}
