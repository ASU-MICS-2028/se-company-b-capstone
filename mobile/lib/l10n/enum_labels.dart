import '../core/validation/odometer_input_error.dart';
import '../features/reminders/domain/entities/reminder_entity.dart';
import '../features/service_logs/domain/entities/service_key.dart';
import '../features/vehicles/domain/entities/vehicle_reminder_summary.dart';
import '../features/vehicles/domain/entities/vehicle_enums.dart';
import 'gen/app_localizations.dart';

/// Short name used on the service picker tiles.
String serviceTileLabel(AppLocalizations l10n, ServiceKey key) => switch (key) {
  ServiceKey.engineOilAndFilter => l10n.serviceTileEngineOilAndFilter,
  ServiceKey.engineOil => l10n.serviceTileEngineOil,
  _ => serviceHistoryLabel(l10n, key),
};

/// Full name used in history, confirmations and reminders.
String serviceHistoryLabel(AppLocalizations l10n, ServiceKey key) =>
    switch (key) {
      ServiceKey.engineOilAndFilter => l10n.serviceHistoryEngineOilAndFilter,
      ServiceKey.tyreRotation => l10n.serviceTyreRotation,
      ServiceKey.brakeInspection => l10n.serviceBrakeInspection,
      ServiceKey.cabinAirFilter => l10n.serviceCabinAirFilter,
      ServiceKey.engineAirFilter => l10n.serviceEngineAirFilter,
      ServiceKey.brakeFluid => l10n.serviceBrakeFluid,
      ServiceKey.engineOil => l10n.serviceHistoryEngineOil,
      ServiceKey.other => l10n.serviceOther,
    };

/// A backend-supplied service name. English keeps the backend's wording;
/// other languages use the app's translation for [serviceKey], or the
/// backend label when the key is unknown.
String serviceKeyLabel(
  AppLocalizations l10n,
  String serviceKey,
  String backendLabel,
) {
  if (l10n.localeName == 'en' && backendLabel.trim().isNotEmpty) {
    return backendLabel;
  }
  for (final key in ServiceKey.values) {
    if (key.wire == serviceKey) return serviceHistoryLabel(l10n, key);
  }
  return backendLabel;
}

/// The reminder's name in the user's language (see [serviceKeyLabel]).
String reminderLabel(AppLocalizations l10n, ReminderEntity reminder) =>
    serviceKeyLabel(l10n, reminder.serviceKey, reminder.label);

/// A reminder's state as text. English keeps the backend's state label.
String reminderStateText(AppLocalizations l10n, ReminderEntity reminder) {
  if (l10n.localeName == 'en' && reminder.stateLabel.trim().isNotEmpty) {
    return reminder.stateLabel;
  }
  return reminderStateLabel(l10n, reminder.state);
}

String reminderStateLabel(AppLocalizations l10n, ReminderStateKind state) =>
    switch (state) {
      ReminderStateKind.ok => l10n.reminderStateOk,
      ReminderStateKind.approaching => l10n.reminderStateApproaching,
      ReminderStateKind.overdue => l10n.reminderStateOverdue,
      ReminderStateKind.unknown => l10n.reminderStateUnknown,
    };

String powertrainLabel(AppLocalizations l10n, Powertrain value) =>
    switch (value) {
      Powertrain.petrol => l10n.powertrainPetrol,
      Powertrain.diesel => l10n.powertrainDiesel,
      Powertrain.hybrid => l10n.powertrainHybrid,
      Powertrain.plugInHybrid => l10n.powertrainPlugInHybrid,
      Powertrain.electric => l10n.powertrainElectric,
    };

String bodyStyleLabel(AppLocalizations l10n, BodyStyle value) =>
    switch (value) {
      BodyStyle.sedan => l10n.bodyStyleSedan,
      BodyStyle.hatchback => l10n.bodyStyleHatchback,
      BodyStyle.suv => l10n.bodyStyleSuv,
      BodyStyle.other => l10n.bodyStyleOther,
      BodyStyle.unknown => l10n.commonDontKnow,
    };

String sourceMarketLabel(AppLocalizations l10n, SourceMarket value) =>
    switch (value) {
      SourceMarket.us => l10n.sourceMarketUs,
      SourceMarket.ca => l10n.sourceMarketCa,
      SourceMarket.gh => l10n.sourceMarketGh,
      SourceMarket.other => l10n.sourceMarketOther,
      SourceMarket.unknown => l10n.commonDontKnow,
    };

String drivingConditionLabel(AppLocalizations l10n, DrivingCondition value) =>
    switch (value) {
      DrivingCondition.normal => l10n.drivingConditionNormal,
      DrivingCondition.primarilyDirtOrDusty => l10n.drivingConditionDusty,
      DrivingCondition.otherSpecialUse => l10n.drivingConditionSpecialUse,
      DrivingCondition.unknown => l10n.commonDontKnow,
    };

/// "Petrol sedan" / "Berline essence". Only the powertrain when the body
/// style is other or unknown.
String vehicleTypeLabel(
  AppLocalizations l10n,
  Powertrain powertrain,
  BodyStyle body,
) {
  final p = powertrainLabel(l10n, powertrain);
  final inPhrase = l10n.localeName == 'fr' ? p.toLowerCase() : p;
  return switch (body) {
    BodyStyle.sedan => l10n.vehicleTypeSedan(inPhrase),
    BodyStyle.hatchback => l10n.vehicleTypeHatchback(inPhrase),
    BodyStyle.suv => l10n.vehicleTypeSuv(inPhrase),
    BodyStyle.other || BodyStyle.unknown => p,
  };
}

/// Odometer error text. Service logs and the add-car wizard word these
/// differently, so pass [serviceLog] from the service-log screens.
String odometerErrorText(
  AppLocalizations l10n,
  OdometerInputError error, {
  bool serviceLog = false,
}) {
  if (serviceLog) {
    return switch (error) {
      OdometerInputError.empty ||
      OdometerInputError.notWholeNumber => l10n.serviceLogOdometerErrorWhole,
      OdometerInputError.negative => l10n.serviceLogOdometerErrorNegative,
      OdometerInputError.outOfRange => l10n.serviceLogOdometerErrorRange,
    };
  }
  return switch (error) {
    OdometerInputError.empty => l10n.odometerErrorEmpty,
    OdometerInputError.negative => l10n.odometerErrorNegative,
    OdometerInputError.notWholeNumber ||
    OdometerInputError.outOfRange => l10n.odometerErrorRange,
  };
}

/// Garage reminder status. English keeps the backend's own state label.
String vehicleReminderStateLabel(
  AppLocalizations l10n,
  VehicleReminderStatus status,
  String backendLabel,
) {
  if (l10n.localeName == 'en' && backendLabel.trim().isNotEmpty) {
    return backendLabel;
  }
  return switch (status) {
    VehicleReminderStatus.ok => l10n.reminderStateOk,
    VehicleReminderStatus.approaching => l10n.reminderStateApproaching,
    VehicleReminderStatus.overdue => l10n.reminderStateOverdue,
    VehicleReminderStatus.unknown => l10n.reminderStateUnknown,
  };
}
