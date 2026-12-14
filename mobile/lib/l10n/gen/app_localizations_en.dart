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
}
