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
      'We store your account details, cars, mileage and service records so we can tell you what is due and why. If you add a photo of your car, it is kept in private storage run for us by our hosting provider, and only you can see it. If Nkenten arranges a mechanic for you, we send you one text message when they accept. When you sign up or reset your password, we may send a one-time code to your phone by text message or to your email. When you send a garage a request, we tell the mechanic by text message and email, and when they accept or decline, we tell you by text message and by email if your account has one; the email goes through our email provider. Your location is only used while you search for nearby mechanics and is never stored. Messages, photos and engine recordings you send to the AutoCare assistant go to an AI service (Anthropic) to get an answer; we don\'t store them, and your name and email are not sent.';

  @override
  String get accountDeleteData => 'Ask us to delete your data';

  @override
  String get accountDeleteDataBody =>
      'We\'ll remove your account, cars, photos and service history. This can\'t be undone.\n\nEnter your current password to confirm.';

  @override
  String get accountLogOut => 'Log out';

  @override
  String get commonClose => 'Close';

  @override
  String get accountWhatWeStoreSummary =>
      'Your car records and photos. Location only while searching.';

  @override
  String get accountDeletionTitle => 'Delete your account?';

  @override
  String get accountDeletedBody =>
      'We’ve deleted your account, cars and records. You’re now logged out.';

  @override
  String get accountDeleted => 'Account deleted';

  @override
  String get accountDeletionSubmitting => 'Submitting…';

  @override
  String get accountDeletionImmediate => 'Delete my data';

  @override
  String get accountDeletionWrongPassword => 'Incorrect password';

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
      'Mechanic? Use the AutoCare Mechanic app. Nkenten sets up your account.';

  @override
  String get loginInviteLead => 'First time here? ';

  @override
  String get loginMechanicCodeLink => 'Use the code Nkenten texted you.';

  @override
  String get inviteTitle => 'Set up your account';

  @override
  String get inviteBody =>
      'Nkenten has set up your listing. Enter the sign-in code they texted you, then choose a password so you can update your availability.';

  @override
  String get inviteCodeLabel => 'Sign-in code';

  @override
  String get inviteCodeHelper => 'From the text Nkenten sent you';

  @override
  String get inviteCodeRequired => 'Enter the code from the text';

  @override
  String get inviteNewPassword => 'New password';

  @override
  String get inviteSubmit => 'Set password and continue';

  @override
  String get inviteWrongCode =>
      'That code isn\'t right. Check the text from Nkenten and try again.';

  @override
  String get inviteExpired =>
      'This code has expired or was already used. Ask Nkenten for a new one.';

  @override
  String get inviteAccountExists =>
      'This phone number already has an account. Log in instead.';

  @override
  String get commonBack => 'Back';

  @override
  String get roleDriver => 'Driver';

  @override
  String get roleMechanic => 'Mechanic';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNotYet => 'Not yet';

  @override
  String commonPercent(int value) {
    return '$value%';
  }

  @override
  String get findAMechanic => 'Find a mechanic';

  @override
  String get logAService => 'Log a service';

  @override
  String vehicleRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get vehicleRemoveBody =>
      'This removes the car, its odometer history, and logged services from your garage.';

  @override
  String get vehicleLoadError => 'Could not load car details';

  @override
  String get vehicleScheduleSupported => 'Schedule supported';

  @override
  String get vehicleCarDetails => 'Car details';

  @override
  String get vehicleEditDetails => 'Edit car details';

  @override
  String get vehicleTabOverview => 'Overview';

  @override
  String get vehicleTabReminders => 'Reminders';

  @override
  String get vehicleTabHistory => 'History';

  @override
  String get vehicleRemindersLimited => 'Reminders limited';

  @override
  String get vehicleRemindersSupported => 'Reminders supported';

  @override
  String get vehicleConfirmManualForCar =>
      'Confirm your details match your owner\'s manual to turn on reminders for this car.';

  @override
  String get vehicleNoVerifiedSchedule =>
      'We don\'t have a verified maintenance schedule for this car yet, so we won\'t guess intervals. Check your owner\'s manual or ask a mechanic.';

  @override
  String get vehicleConfirmManualButton => 'Confirm owner\'s manual';

  @override
  String get vehicleNoServicesYet =>
      'No services logged yet. Log your last service so we know what\'s due.';

  @override
  String get vehicleMakeAndModel => 'Make & model';

  @override
  String get vehicleModelYear => 'Model year';

  @override
  String get vehicleEngine => 'Engine';

  @override
  String get vehicleBodyStyle => 'Body style';

  @override
  String get vehicleFirstSoldIn => 'First sold in';

  @override
  String get vehicleDrivingConditions => 'Driving conditions';

  @override
  String get vehicleOdometer => 'Odometer';

  @override
  String get vehicleScheduleSource => 'Schedule source';

  @override
  String get vehicleManualEntry => 'Manual entry (reminders limited)';

  @override
  String vehicleCatalogue(String id) {
    return 'Catalogue $id';
  }

  @override
  String get vehicleManualConfirmed => 'Owner\'s manual confirmed';

  @override
  String get vehicleRemoveCar => 'Remove car';

  @override
  String get vehicleNickname => 'Nickname (optional)';

  @override
  String get vehicleNicknameHint => 'e.g. Family Corolla';

  @override
  String get vehicleManualCheckbox =>
      'I\'ve checked these details match my owner\'s manual';

  @override
  String get vehicleSaveChanges => 'Save changes';

  @override
  String get addWhichCar => 'Which car is it?';

  @override
  String get vehicleMake => 'Make';

  @override
  String get vehicleModel => 'Model';

  @override
  String get addMakeHint => 'e.g. Nissan';

  @override
  String get addModelHint => 'e.g. Almera';

  @override
  String get addChooseMake => 'Choose make';

  @override
  String get addChooseModel => 'Choose model';

  @override
  String get addChooseYear => 'Choose year';

  @override
  String get addChooseListed => 'Choose from listed cars';

  @override
  String get addNotListed => 'My car isn\'t listed';

  @override
  String get addWhereSold => 'Where was it first sold?';

  @override
  String get addWhereSoldBody =>
      'Schedules depend on this. Many cars in Ghana were first sold in the US or Canada. The sticker in the driver\'s door often says.';

  @override
  String get addEngineAndBody => 'Engine and body';

  @override
  String get addEngineBodyHelper =>
      'Not sure? Choose \"I don\'t know\". We\'ll show \"Schedule unknown\" rather than guess.';

  @override
  String get addHowFar => 'How far has it driven?';

  @override
  String get addOdometerKm => 'Odometer (km)';

  @override
  String get addOdometerHelper =>
      'The total on your dashboard, not the trip meter';

  @override
  String get addWhereFind => 'Where do I find this?';

  @override
  String get addPhotoTitle => 'Add a photo of your car';

  @override
  String get addPhotoBody =>
      'Optional. Only you can see it. Try to keep number plates and people out of the picture. Until you add one, we show an illustration of a similar car.';

  @override
  String get photoSheetBody =>
      'Only you can see it. It helps you tell your cars apart.';

  @override
  String get photoTake => 'Take a photo';

  @override
  String get photoChoose => 'Choose from your photos';

  @override
  String get photoUploadFailed =>
      'Your car is saved, but the photo didn\'t upload. We show an illustration for now.';

  @override
  String vehiclePhotoOf(String vehicle) {
    return 'Photo of $vehicle';
  }

  @override
  String get addTakePhoto => 'Take or choose a photo';

  @override
  String get addSkipForNow => 'Skip for now';

  @override
  String get addFindingOdometer => 'Finding your odometer';

  @override
  String get addOdometerHelpBody =>
      '1. Turn the ignition on and look at the instrument cluster behind the steering wheel.\n\n2. Look for the total distance labelled ODO (not TRIP A or TRIP B, which reset).\n\n3. If your US-import car shows miles (mi), multiply by 1.61 to enter kilometres (for example, 30,000 mi ≈ 48,300 km).';

  @override
  String get addACar => 'Add a car';

  @override
  String addStepOf(int step) {
    return 'Step $step of 4';
  }

  @override
  String get addStandBack => 'Stand back so the whole car fits';

  @override
  String get addIllustration => 'Illustration of a similar car';

  @override
  String addCarAdded(String name) {
    return '$name added';
  }

  @override
  String addFollowingGuide(String make) {
    return 'Following $make\'s guide for this car.';
  }

  @override
  String get addConfirmManual =>
      'Confirm your details match your owner\'s manual to turn on reminders.';

  @override
  String get addNoVerifiedSchedule =>
      'No verified schedule, so reminders are limited.';

  @override
  String get addWhichGuide => 'Which guide?';

  @override
  String get addWhatStillWorks => 'What still works?';

  @override
  String addWhichGuideBody(String make, String model, String catalogue) {
    return 'We use the official $make $model maintenance schedule (catalogue $catalogue) and show the exact source on every reminder.';
  }

  @override
  String get addCatalogueVerified => 'verified';

  @override
  String get addConfirmLaterBody =>
      'Open Car details → Edit any time to confirm your owner\'s manual and enable reminders. Until then, you can still log services and find mechanics Nkenten has assessed.';

  @override
  String get addStillWorksBody =>
      'You can still record every service, keep your odometer history in one place, and find mechanics Nkenten has assessed.';

  @override
  String get addOneMoreThing => 'One more thing';

  @override
  String get addLogLastServiceBody =>
      'Log your last service so we know what\'s due.';

  @override
  String get addLogLastService => 'Log your last service';

  @override
  String get addGoToGarage => 'Go to garage';

  @override
  String get garageYourGarage => 'Your garage';

  @override
  String get garageAddAnother => 'Add another car';

  @override
  String garageHi(String name) {
    return 'Hi $name';
  }

  @override
  String get garageAddFirst => 'Add your first car';

  @override
  String get garageAddFirstBody =>
      'Get reminders that say why a service is due.';

  @override
  String garageOverdueCount(int count) {
    return '$count overdue';
  }

  @override
  String garageApproachingCount(int count) {
    return '$count approaching';
  }

  @override
  String get commonOr => ' or ';

  @override
  String get commonSavedOffline =>
      'Saved on your phone. It\'ll sync when you\'re back online.';

  @override
  String reminderSnoozedUntil(String date) {
    return 'Snoozed until $date.';
  }

  @override
  String reminderDueNowParts(String parts) {
    return 'Due now ($parts).';
  }

  @override
  String get reminderDueNow => 'Due now.';

  @override
  String reminderDueBy(String parts) {
    return 'Due by $parts.';
  }

  @override
  String reminderSnoozedBanner(String date) {
    return 'Snoozed until $date. Back sooner if overdue.';
  }

  @override
  String reminderSource(String title) {
    return 'Source: $title';
  }

  @override
  String reminderEveryKm(String km) {
    return 'every $km km';
  }

  @override
  String reminderEveryMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'every $months months',
      one: 'every month',
    );
    return '$_temp0';
  }

  @override
  String reminderSchedule(String parts) {
    return 'Schedule: $parts.';
  }

  @override
  String reminderLastServiceAt(String date, String km) {
    return 'Last service: $date at $km km.';
  }

  @override
  String reminderLastService(String date) {
    return 'Last service: $date.';
  }

  @override
  String get reminderWhyDue => 'Why is this due?';

  @override
  String get reminderCalculatedFrom =>
      'Calculated from your verified maintenance schedule and logged service history.';

  @override
  String get reminderMarkDone => 'Mark as done';

  @override
  String get reminderChangeSnooze => 'Change snooze';

  @override
  String get reminderSnooze => 'Snooze';

  @override
  String get reminderCannotSnoozeHelp =>
      'Overdue reminders can\'t be snoozed. Find a mechanic, or mark it done if it\'s been done.';

  @override
  String get remindersOdometerSaved => 'Odometer saved. Reminders updated.';

  @override
  String remindersCodeReported(String code) {
    return 'Dashboard code $code reported.';
  }

  @override
  String get remindersLoadError => 'Could not load reminders.';

  @override
  String get remindersOdometerStale =>
      'Your odometer reading is over 30 days old.';

  @override
  String get remindersUpdateOdometer => 'Update odometer';

  @override
  String remindersThingsNeedDoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things need doing',
      one: '1 thing needs doing',
    );
    return '$_temp0';
  }

  @override
  String get remindersAllUpToDate => 'All up to date';

  @override
  String get remindersComingUp => 'Coming up';

  @override
  String get remindersNoVerifiedSchedule =>
      'No verified schedule for this car.';

  @override
  String get remindersWhatCanIDo => 'What can I do?';

  @override
  String get remindersConfirmToUnlock =>
      'Check your owner\'s manual and confirm your car details to unlock verified reminders. You can still log services and find mechanics Nkenten has assessed.';

  @override
  String get remindersNoGuessing =>
      'We don\'t guess intervals when we don\'t have a verified schedule for your car. Check your owner\'s manual, keep logging services here, or ask a mechanic Nkenten has assessed.';

  @override
  String remindersRowSnoozed(String state, String date) {
    return '$state · snoozed until $date';
  }

  @override
  String remindersRowUpdateOdometer(String state) {
    return '$state · update odometer';
  }

  @override
  String remindersRowDueBy(String state, String date) {
    return '$state · due by $date';
  }

  @override
  String remindersRowDueAt(String state, String km) {
    return '$state · due at $km km';
  }

  @override
  String remindersUpToDateHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more are fine',
      one: '1 is up to date',
    );
    return '$_temp0';
  }

  @override
  String get remindersDashboardFirst => 'Your dashboard comes first';

  @override
  String get remindersDashboardSooner =>
      'Your dashboard may ask for a service sooner.';

  @override
  String remindersCode(String code) {
    return 'Code $code';
  }

  @override
  String get remindersReportCode => 'Report a dashboard code';

  @override
  String get snoozeOneWeek => 'For 1 week';

  @override
  String get snoozeTwoWeeks => 'For 2 weeks';

  @override
  String get snoozeOneMonth => 'For 1 month';

  @override
  String get snoozeTitle => 'Snooze this reminder';

  @override
  String get snoozeBody =>
      'It comes back on the date you pick. If it becomes overdue first, it comes back straight away.';

  @override
  String snoozeUntil(String date) {
    return 'Until $date';
  }

  @override
  String get odometerEnterCurrent => 'Enter your current odometer reading.';

  @override
  String get odometerWhereToFind => 'Where to find your odometer';

  @override
  String get odometerWhereToFindBody =>
      'Look at the total kilometres on your dashboard behind the steering wheel — usually marked ODO (not Trip A or Trip B). Enter the whole number without decimals.';

  @override
  String odometerLastReading(String km) {
    return 'Last reading: $km km';
  }

  @override
  String odometerLastReadingOn(String km, String date) {
    return 'Last reading: $km km on $date';
  }

  @override
  String get odometerEnterTotal =>
      'Enter the total kilometres shown on your dashboard.';

  @override
  String get odometerReadingToday => 'Reading today (km)';

  @override
  String get odometerMuchHigher =>
      'This mileage is much higher than your previous reading. Is it correct?';

  @override
  String get odometerLower =>
      'This mileage is lower than your previous reading. Is it correct?';

  @override
  String odometerYesRight(String km) {
    return 'Yes, $km km is right';
  }

  @override
  String get odometerSaveReading => 'Save reading';

  @override
  String get minderReportCode => 'Report code';

  @override
  String minderReportCodeValue(String code) {
    return 'Report code $code';
  }

  @override
  String get minderEnterCode => 'Enter the dashboard code shown on your car.';

  @override
  String get minderWhichCode => 'Which code is on your dashboard?';

  @override
  String get minderWhichCodeBody =>
      'Choose the code shown with the spanner symbol. The matching reminder becomes due now.';

  @override
  String get minderCode7Hint => 'Replace brake fluid';

  @override
  String get minderCodeAHint => 'Replace engine oil';

  @override
  String get minderCode2Hint => 'Replace engine and cabin air filters';

  @override
  String get minderAnotherCode => 'Another code';

  @override
  String get minderAnotherCodeHint =>
      'We\'ll note it. Check your manual for its meaning.';

  @override
  String get minderDashboardCode => 'Dashboard code';

  @override
  String get minderCodeHint => 'e.g. 0 or B1';

  @override
  String commonYesIsRight(String value) {
    return 'Yes, $value is right';
  }

  @override
  String get commonNext => 'Next';

  @override
  String get commonNo => 'No';

  @override
  String get commonNotSure => 'Not sure';

  @override
  String get logDateOfService => 'Date of service';

  @override
  String get logSavedOil => 'Service saved. Engine oil is up to date.';

  @override
  String logSavedOne(String service) {
    return 'Service saved. $service logged.';
  }

  @override
  String get logSaved => 'Service saved.';

  @override
  String get logWhatWasDone => 'What was done?';

  @override
  String get logPickEverything => 'Pick everything on the receipt.';

  @override
  String get logFewerServices => 'Fewer services';

  @override
  String get logMoreServices => 'More services';

  @override
  String get logWhenDone => 'When was it done?';

  @override
  String get logDateOnReceipt => 'The date on the receipt';

  @override
  String get logMuchHigher => 'Much higher than your last reading';

  @override
  String get logLower => 'Lower than your last reading';

  @override
  String logOptionalLastReading(String km) {
    return 'Optional. Last reading: $km km';
  }

  @override
  String logOptionalLastReadingOn(String km, String date) {
    return 'Optional. Last reading: $km km on $date';
  }

  @override
  String get logOptionalEnterKm =>
      'Optional. Enter whole kilometres from your dashboard.';

  @override
  String get logWhatOdometerSaid => 'What did the odometer say?';

  @override
  String get logOdometerAtService => 'Odometer at the service (km)';

  @override
  String get logChangeReading => 'Change the reading';

  @override
  String get logSkipDontKnow => 'Skip, I don\'t know';

  @override
  String get logOneLastQuestion => 'One last question';

  @override
  String get logCheckAndSave => 'Check and save';

  @override
  String get logOilGradeQuestion =>
      'Was the oil the grade in your owner\'s manual?';

  @override
  String get logReviewDetails => 'Review your service details before saving.';

  @override
  String get logOilYesHint => 'Reminders use the normal interval';

  @override
  String get logOilNoHint =>
      'We won\'t use the normal oil interval. Check your manual for when to change it next.';

  @override
  String get logOilNotSureHint =>
      'We won\'t use the normal oil interval. We\'ll ask you to check your manual.';

  @override
  String get logYoureSaving => 'YOU\'RE SAVING';

  @override
  String get logNotes => 'Notes (optional)';

  @override
  String get logNotesHint => 'e.g. Garage name or parts used';

  @override
  String get logSaveService => 'Save service';

  @override
  String get logYourLastReading => 'your last reading';

  @override
  String logIsMuchHigher(String entered, String latest) {
    return '$entered is much higher than $latest';
  }

  @override
  String logIsLower(String entered, String latest) {
    return '$entered is lower than $latest';
  }

  @override
  String logLastReadingShort(String km) {
    return 'Last reading: $km.';
  }

  @override
  String logLastReadingShortOn(String km, String date) {
    return 'Last reading: $km on $date.';
  }

  @override
  String get logDoubleCheck => 'Double-check this reading before saving.';

  @override
  String get logService => 'Service';

  @override
  String get logOilUpToDateRefreshed =>
      'Engine oil is up to date. Your reminders have been refreshed.';

  @override
  String get logHistoryUpdated =>
      'Your service history and reminders have been updated.';

  @override
  String get logServiceLogged => 'Service logged';

  @override
  String get historyChangeOdometer => 'Change odometer reading';

  @override
  String historyEnterRightReading(String service) {
    return 'Enter the right odometer reading (km) for $service.';
  }

  @override
  String get historySaveAndSync => 'Save & sync';

  @override
  String get historyLoadError => 'Could not load service history.';

  @override
  String get historyEmptyTitle => 'No services logged yet';

  @override
  String get historyEmptyBody =>
      'Your past oil changes, tyre rotations, and inspections will show here newest first.';

  @override
  String get historySyncing => 'Syncing saved services...';

  @override
  String get historyHeading => 'SERVICE HISTORY';

  @override
  String get historyWaitingToSync => 'Waiting to sync';

  @override
  String get historyThisReading => 'this reading';

  @override
  String historyNeedsAttention(String service) {
    return 'Needs attention · $service';
  }

  @override
  String get historyNeedsConfirmation =>
      'This saved reading needs your confirmation before syncing.';

  @override
  String get historyChangeReading => 'Change reading';

  @override
  String get historyDiscard => 'Discard';

  @override
  String mechDistance(String place, String km) {
    return '$place · about $km km';
  }

  @override
  String get mechJustNow => 'just now';

  @override
  String mechMinutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String mechHoursAgo(int hours) {
    return '$hours h ago';
  }

  @override
  String mechDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String get mechAvailable => 'Available';

  @override
  String get mechBusy => 'Busy';

  @override
  String get mechUnavailable => 'Unavailable';

  @override
  String get mechAvailabilityUnknown => 'Availability unknown';

  @override
  String mechUnknownLastReport(String ago) {
    return 'Availability unknown · last report $ago';
  }

  @override
  String mechReported(String status, String ago) {
    return '$status · reported $ago';
  }

  @override
  String mechNotChecked(int count, String service) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count not checked for $service',
    );
    return '$_temp0';
  }

  @override
  String mechServiceArea(String place, String km) {
    return '$place · works within $km km';
  }

  @override
  String mechProfileAgo(String status, String ago) {
    return '$status · $ago (not an arrival time)';
  }

  @override
  String get mechUnknownCallFirst =>
      'Availability unknown. Call before you go.';

  @override
  String mechAssessedBy(String date) {
    return 'Assessed $date by a Nkenten assessor.';
  }

  @override
  String mechMoreSkills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more skills, not checked',
      one: '1 more skill, not checked',
    );
    return '$_temp0';
  }

  @override
  String get errorLocationOff =>
      'Location is turned off on your phone. Type your neighbourhood instead.';

  @override
  String get errorLocationDenied =>
      'Nkenten can\'t use your location. Type your neighbourhood instead.';

  @override
  String get errorLocationBlocked =>
      'Location is blocked for Nkenten in your phone settings. Type your neighbourhood instead.';

  @override
  String get errorLocationNotFound =>
      'We couldn\'t find your location. Type your neighbourhood instead.';

  @override
  String get commonHide => 'Hide';

  @override
  String get commonShow => 'Show';

  @override
  String get commonOk => 'OK';

  @override
  String get commonNotNow => 'Not now';

  @override
  String get pushOpen => 'Open';

  @override
  String get mechYou => 'you';

  @override
  String mechNearWithin(String origin, String km) {
    return 'Near $origin · within $km km';
  }

  @override
  String get mechSearching => 'Searching…';

  @override
  String mechUnknownNeighbourhood(String place) {
    return 'We don\'t cover $place yet. Did you mean one of these?';
  }

  @override
  String get mechBestMatch => 'BEST MATCH';

  @override
  String get mechOtherOptions => 'OTHER OPTIONS';

  @override
  String get mechNoAssessedHere => 'No assessed mechanics here yet';

  @override
  String get mechAllUnavailableTitle =>
      'Mechanics nearby are currently unavailable';

  @override
  String get mechChangeSearch => 'Change service or area';

  @override
  String mechNoneWithin(String km, String origin) {
    return 'No checked mechanic within $km km of $origin.';
  }

  @override
  String mechSearchWithinKm(String km) {
    return 'Search within $km km';
  }

  @override
  String get mechAllUnavailableBody =>
      'Checked mechanics nearby reported they are unavailable.';

  @override
  String get mechIncludeUnavailable => 'Include unavailable';

  @override
  String get mechWidest => '40 km is the widest search.';

  @override
  String mechNotCheckedForHeading(String service) {
    return 'NOT CHECKED FOR $service';
  }

  @override
  String get mechSkillsNotChecked => 'Nkenten hasn\'t checked these skills.';

  @override
  String get mechLoading => 'Loading mechanic…';

  @override
  String get mechBackToResults => 'Back to results';

  @override
  String get mechCheckedByNkentenHeading => 'CHECKED BY NKENTEN';

  @override
  String get mechSkillsNotCheckedYet =>
      'Nkenten hasn\'t checked this mechanic\'s skills yet.';

  @override
  String get mechChecked => 'Checked';

  @override
  String get mechNotCheckedYet => 'Not checked by Nkenten yet';

  @override
  String get mechListingUnavailable => 'This listing isn\'t available';

  @override
  String get mechUnderReview =>
      'It may be under review. Pick another mechanic.';

  @override
  String get mechMechanic => 'Mechanic';

  @override
  String get mechLoadingServices => 'Loading services…';

  @override
  String get mechServicesLoadError => 'Could not load services.';

  @override
  String get mechWeList =>
      'We list mechanics whose skills Nkenten has checked in person.';

  @override
  String get mechSearchWithin => 'Search within';

  @override
  String get mechSearch => 'Search';

  @override
  String get mechFindingLocation => 'Finding your location…';

  @override
  String get mechUseMyLocationInstead => 'Use my location instead';

  @override
  String get mechNotCheckedByNkenten => 'Not checked by Nkenten';

  @override
  String get mechDemoContact =>
      'Demo garage, made up for testing. In the live app this opens your phone to call. A call is for questions only. It does not book a service.';

  @override
  String get mechRequestService => 'Request service';

  @override
  String get mechCallGarage => 'Call the garage';

  @override
  String mechCallName(String name) {
    return 'Call $name';
  }

  @override
  String mechRequestTitle(String service) {
    return 'Request $service?';
  }

  @override
  String mechRequestBody(String name) {
    return '$name gets your request and accepts or declines it. You can follow it in My requests.';
  }

  @override
  String get mechSendRequest => 'Send request';

  @override
  String get mechRequestSent => 'Request sent';

  @override
  String mechRequestSentBody(String name) {
    return '$name will accept or decline. You will see the answer in My requests.';
  }

  @override
  String get mechBackToMechanics => 'Back to Mechanics';

  @override
  String get mechRequestPending =>
      'You already sent this garage a request. You will see its answer in My requests.';

  @override
  String get mechRequestPaused =>
      'This garage isn\'t taking requests right now. Pick another mechanic.';

  @override
  String get mechRequestDailyLimit =>
      'You\'ve sent 3 requests today. Please try again tomorrow.';

  @override
  String get mechNoContactDetails =>
      'Contact details for this garage aren\'t in the app yet.';

  @override
  String get mechLocationTitle => 'Use your location for this search?';

  @override
  String get mechLocationBody =>
      'Used once for this search. Never saved or shared.';

  @override
  String get mechUseMyLocation => 'Use my location';

  @override
  String get mechNeighbourhood => 'Neighbourhood';

  @override
  String get mechNeighbourhoodHint => 'e.g. Osu';

  @override
  String get mechWhatDoYouNeed => 'What do you need?';

  @override
  String mechWhatDoYouNeedValue(String value) {
    return 'What do you need? $value';
  }

  @override
  String get mechNotSearchableYet => 'Not available to search yet';

  @override
  String get mechChooseService => 'Choose a service';

  @override
  String get commonOdometerHint => 'e.g. 53 400';

  @override
  String get addYearHint => 'e.g. 2016';

  @override
  String get mlOverline => 'MY LISTING';

  @override
  String get mlRightNow => 'Right now I am…';

  @override
  String get mlAvailableHint => 'Can take a job today';

  @override
  String get mlBusyHint => 'Taking bookings for later';

  @override
  String get mlUnavailableHint => 'Hidden from search';

  @override
  String get mlUpdate => 'Update availability';

  @override
  String mlLastUpdated(String when) {
    return 'Last updated $when. After 24 hours drivers see \"Availability unknown\".';
  }

  @override
  String get mlLastUpdatedJustNow => 'Last updated just now.';

  @override
  String get mlNeverReported =>
      'You haven\'t set your availability yet, so drivers see \"Availability unknown\".';

  @override
  String mlSaved(String status) {
    return 'Saved. Drivers now see \"$status · reported just now\".';
  }

  @override
  String get mlPaused =>
      'Paused while Nkenten reviews a complaint. Drivers can\'t find you for now.';

  @override
  String mlPausedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get mlPausedFooter => 'Nkenten will contact you to hear your side.';

  @override
  String get mlPhoneShared =>
      'Drivers you accept will see this account\'s phone number.';

  @override
  String get mlNoListing =>
      'No listing is linked to this account yet. Please contact Nkenten.';

  @override
  String get errorListingPaused =>
      'Your listing is paused, so you can\'t change your availability.';

  @override
  String get mlNotPublished =>
      'Drivers can\'t find you yet. Your listing appears in search once Nkenten has checked one of your services.';

  @override
  String get accountIllustrationCredit =>
      'Illustrations by Storyset (storyset.com)';

  @override
  String get assistantFabLabel => 'Ask AutoCare assistant';

  @override
  String get assistantTitle => 'AutoCare assistant';

  @override
  String get assistantGreeting =>
      'Hi! I\'m your AutoCare assistant. Tell me what\'s wrong with your car, record the engine sound, or snap a photo of a warning light or part, and I\'ll help you figure it out.';

  @override
  String get assistantSuggestNoise => 'Strange engine noise';

  @override
  String get assistantSuggestWarningLight => 'Warning light on';

  @override
  String get assistantSuggestNoStart => 'Car won\'t start';

  @override
  String get assistantInputHint => 'Describe the problem';

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantRecord => 'Record engine sound';

  @override
  String get assistantStopRecording => 'Stop recording';

  @override
  String assistantRecording(String elapsed, String max) {
    return 'Recording $elapsed / $max';
  }

  @override
  String get assistantAddPhoto => 'Add a photo';

  @override
  String get assistantTakePhoto => 'Take photo';

  @override
  String get assistantChoosePhoto => 'Choose from gallery';

  @override
  String assistantEngineSound(String duration) {
    return 'Engine sound · $duration';
  }

  @override
  String get assistantPhoto => 'Photo';

  @override
  String get assistantRemoveAttachment => 'Remove';

  @override
  String get assistantTyping => 'AutoCare is thinking…';

  @override
  String get assistantSoundMatch => 'Sound match';

  @override
  String get assistantOffline =>
      'You\'re offline. Check your connection, then tap Retry.';

  @override
  String get assistantTooLarge =>
      'That file is too big to send. Try a shorter recording or another photo.';

  @override
  String get assistantUnavailable =>
      'The assistant isn\'t available right now. Please try again in a few minutes.';

  @override
  String get assistantAttachmentMissing =>
      'The recording or photo is no longer on the phone. Please add it again.';

  @override
  String get assistantMicDenied =>
      'Allow microphone access for AutoCare in Settings to record the engine sound.';

  @override
  String get assistantPhotoFailed =>
      'Couldn\'t open the camera or photos. Check AutoCare\'s permissions in Settings.';

  @override
  String get assistantSubtitle => 'Car trouble help, any time';

  @override
  String get assistantWelcomeTitle => 'What\'s going on with your car?';

  @override
  String get assistantUrgencyStop => 'Stop driving now';

  @override
  String get assistantUrgencySoon => 'See a mechanic soon';

  @override
  String get assistantNotInspection => 'This isn\'t a mechanic\'s inspection.';

  @override
  String get assistantDailyLimit =>
      'You\'ve reached today\'s limit of 30 assistant messages. Please try again tomorrow.';

  @override
  String get assistantMediaNoticeTitle =>
      'Photos and recordings go to an AI service';

  @override
  String get assistantMediaNoticeBody =>
      'To answer, AutoCare sends your photo or engine recording, with your message, to an AI service (Anthropic). We don\'t keep them on our servers, and your name and email are not sent.';

  @override
  String get assistantFindMechanic => 'Find a mechanic';

  @override
  String get assistantRecordingHint => 'Hold the phone near the engine';

  @override
  String get assistantQuickReplies => 'Quick replies';

  @override
  String get assistantHistory => 'Past chats';

  @override
  String get assistantHistoryEmpty =>
      'Your chats are kept here, on this phone only.';

  @override
  String get assistantEndChat => 'End chat';

  @override
  String get assistantChatEnded => 'Chat ended. Find it in Past chats.';

  @override
  String get assistantOpenNow => 'Open now';

  @override
  String get assistantDeleteChat => 'Delete chat';

  @override
  String get assistantUseMyLocation => 'Use my location';

  @override
  String get assistantTypeNeighbourhood =>
      'Or type your neighbourhood, like Osu.';

  @override
  String get assistantLocationShared => 'Location shared for this message';

  @override
  String get assistantMechanicsFound => 'Mechanics found';

  @override
  String assistantCheckedFor(String service) {
    return 'Checked for $service';
  }

  @override
  String get mrNavRequests => 'Requests';

  @override
  String get mrNavListing => 'My listing';

  @override
  String mrNavRequestsBadge(int count) {
    return 'Requests, $count new';
  }

  @override
  String mrNewRequestBanner(String title, String area) {
    return 'New request: $title near $area';
  }

  @override
  String get mrNewRequestView => 'View';

  @override
  String get mrTitle => 'Requests';

  @override
  String get mrSubtitle => 'Jobs from drivers near you';

  @override
  String mrNewCount(int count) {
    return 'NEW · $count';
  }

  @override
  String get mrAcceptedHeader => 'ACCEPTED';

  @override
  String mrAway(String place, String km) {
    return '$place · $km km away';
  }

  @override
  String mrAssigned(String place, String km) {
    return 'Assigned by Nkenten · $place · $km km';
  }

  @override
  String mrAssignedNoDistance(String place) {
    return 'Assigned by Nkenten · $place';
  }

  @override
  String get mrAgeNow => 'Now';

  @override
  String mrAgeMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String mrAgeHours(int hours) {
    return '$hours h';
  }

  @override
  String mrAgeDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get mrDetails => 'Details';

  @override
  String get mrHideDetails => 'Hide details';

  @override
  String mrCar(String car) {
    return 'Car: $car';
  }

  @override
  String mrNote(String note) {
    return 'Note: \"$note\"';
  }

  @override
  String get mrNumberAfterAccept => 'Their number is shared once you accept.';

  @override
  String mrDriver(String name, String phone) {
    return 'Driver: $name · $phone';
  }

  @override
  String mrDriverNoPhone(String name) {
    return 'Driver: $name';
  }

  @override
  String get mrDecline => 'Decline';

  @override
  String get mrAccept => 'Accept';

  @override
  String get mrCallDriver => 'Call driver';

  @override
  String mrAcceptedNotice(String name) {
    return 'Accepted. Call $name to confirm.';
  }

  @override
  String get mrAcceptedNoticeNoName => 'Accepted. Call the driver to confirm.';

  @override
  String get mrDeclinedNotice => 'Job declined.';

  @override
  String get mrClosedNotice =>
      'This request was already answered. The list is now up to date.';

  @override
  String get mrPausedNotice =>
      'Your listing is paused, so you can\'t take requests for now.';

  @override
  String get mrDeclineTitle => 'Decline this job?';

  @override
  String get mrDeclineHint => 'Optional: tell us why. The driver isn\'t told.';

  @override
  String get mrReasonTooFar => 'Too far';

  @override
  String get mrReasonBusy => 'Busy right now';

  @override
  String get mrReasonNotMyJob => 'Not a job I do';

  @override
  String get mrDeclineJob => 'Decline job';

  @override
  String get mrEmptyTitle => 'No requests right now';

  @override
  String get mrEmptyBody =>
      'Keep your availability up to date so drivers can find you.';

  @override
  String get mrNoDriverPhone =>
      'This driver didn\'t add a phone number, so there is no number to call.';

  @override
  String get mrDemoCall =>
      'Demo request, made up for testing. In the live app this would call the driver. No call is made.';

  @override
  String mrCallFailed(String phone) {
    return 'Couldn\'t open the phone app. The number is $phone.';
  }

  @override
  String get appTitleMechanic => 'Nkenten AutoCare Mechanic';

  @override
  String get wrongAppMechanicTitle => 'This app is for drivers';

  @override
  String get wrongAppMechanicBody =>
      'You\'re signed in as a mechanic. Your requests and listing are in the AutoCare Mechanic app.';

  @override
  String get wrongAppDriverTitle => 'This app is for mechanics';

  @override
  String get wrongAppDriverBody =>
      'You\'re signed in as a driver. Your cars and reminders are in the AutoCare app.';

  @override
  String get myRequestsTitle => 'My requests';

  @override
  String get myRequestsView => 'View my requests';

  @override
  String get myRequestsAccountSubtitle => 'See which garages have answered';

  @override
  String get myRequestsEmptyTitle => 'No requests yet';

  @override
  String get myRequestsEmptyBody =>
      'Find a mechanic and tap Request service. Their answer shows here.';

  @override
  String get myRequestsFind => 'Find a mechanic';

  @override
  String myRequestsSent(String service, String date) {
    return '$service · sent $date';
  }

  @override
  String myRequestsPendingBody(String name) {
    return 'Waiting for $name to accept or decline.';
  }

  @override
  String myRequestsAcceptedBody(String name) {
    return '$name accepted and will call you.';
  }

  @override
  String get myRequestsDeclinedBody =>
      'This garage can\'t take it. Try another mechanic.';

  @override
  String get myRequestsCancel => 'Cancel request';

  @override
  String get myRequestsCancelTitle => 'Cancel this request?';

  @override
  String myRequestsCancelBody(String name) {
    return '$name won\'t see it any more. You can ask again later.';
  }

  @override
  String get myRequestsKeep => 'Keep it';

  @override
  String get myRequestsCancelled => 'Request cancelled';

  @override
  String get requestStatusPending => 'Waiting for reply';

  @override
  String get requestStatusAccepted => 'Accepted';

  @override
  String get requestStatusDeclined => 'Declined';

  @override
  String get requestStatusCancelled => 'Cancelled';

  @override
  String get errorRequestClosed => 'This request already has an answer.';

  @override
  String get mrCancelledNotice =>
      'The driver cancelled this request. The list is now up to date.';

  @override
  String garageRequestsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more waiting',
      one: '+1 more waiting',
    );
    return '$_temp0';
  }

  @override
  String get garageRequestSection => 'YOUR SERVICE REQUEST';

  @override
  String get authCodeLabel => 'Code';

  @override
  String get authCodeEnterSix => 'Enter the 6-digit code.';

  @override
  String get authCodeWrong => 'That code isn\'t right.';

  @override
  String authCodeWrongTriesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'That code isn\'t right. $count tries left.',
      one: 'That code isn\'t right. 1 try left.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeExpired =>
      'This code has expired. Tap \"Send a new code\".';

  @override
  String get authResendCode => 'Send a new code';

  @override
  String authResendCodeIn(int seconds) {
    return 'Send a new code in ${seconds}s';
  }

  @override
  String get verifyTitle => 'Confirm it’s you';

  @override
  String verifySentTo(String where) {
    return 'We sent a 6-digit code to $where. It expires in 10 minutes.';
  }

  @override
  String get verifySentToFallback =>
      'the phone number or email you signed up with';

  @override
  String verifyNewCodeSent(String where) {
    return 'New code sent to $where.';
  }

  @override
  String get verifyConfirm => 'Confirm';

  @override
  String get verifyOtherAccount => 'Use a different account';

  @override
  String get forgotTitle => 'Reset your password';

  @override
  String get forgotIntro =>
      'Enter the email or phone number you signed up with. We’ll send you a code.';

  @override
  String forgotSent(String login) {
    return 'If an account uses $login, we sent it a 6-digit code. It expires in 10 minutes.';
  }

  @override
  String get forgotEnterLogin => 'Enter your email or phone number.';

  @override
  String get forgotPasswordTooShort =>
      'Use at least 8 characters for the new password.';

  @override
  String get forgotSendCode => 'Send code';

  @override
  String get forgotNewPassword => 'New password';

  @override
  String get forgotSetPassword => 'Set new password';
}
