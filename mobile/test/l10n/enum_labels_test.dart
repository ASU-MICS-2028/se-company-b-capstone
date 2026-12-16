import 'package:autocare_mobile/core/validation/odometer_input_error.dart';
import 'package:autocare_mobile/features/reminders/domain/entities/reminder_entity.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_key.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_enums.dart';
import 'package:autocare_mobile/l10n/enum_labels.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

ReminderEntity _reminder({required String serviceKey, required String label}) =>
    ReminderEntity(
      serviceKey: serviceKey,
      label: label,
      state: ReminderStateKind.overdue,
      stateLabel: 'Overdue',
      trigger: ReminderTriggerKind.time,
      explanation: '',
    );

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final fr = lookupAppLocalizations(const Locale('fr'));

  group('reminderLabel', () {
    test('uses the app translation for a known service key', () {
      final r = _reminder(
        serviceKey: 'engine_oil_and_filter',
        label: 'Engine oil and filter',
      );
      expect(reminderLabel(fr, r), 'Huile moteur et filtre');
      expect(reminderLabel(en, r), 'Engine oil and filter');
    });

    test('falls back to the backend label for an unknown service key', () {
      final r = _reminder(serviceKey: 'spark_plugs', label: 'Spark plugs');
      expect(reminderLabel(fr, r), 'Spark plugs');
    });
  });

  test('reminder states are translated', () {
    expect(reminderStateLabel(fr, ReminderStateKind.overdue), 'En retard');
    expect(reminderStateLabel(en, ReminderStateKind.ok), 'Up to date');
  });

  test('service tile and history labels keep their English wording', () {
    expect(serviceTileLabel(en, ServiceKey.engineOil), 'Engine oil only');
    expect(serviceHistoryLabel(en, ServiceKey.engineOil), 'Engine oil');
    expect(
      serviceTileLabel(fr, ServiceKey.tyreRotation),
      'Permutation des pneus',
    );
  });

  test('vehicle type reads naturally in both languages', () {
    expect(
      vehicleTypeLabel(en, Powertrain.petrol, BodyStyle.sedan),
      'Petrol sedan',
    );
    expect(
      vehicleTypeLabel(en, Powertrain.hybrid, BodyStyle.suv),
      'Hybrid SUV',
    );
    expect(
      vehicleTypeLabel(fr, Powertrain.petrol, BodyStyle.sedan),
      'Berline essence',
    );
    expect(
      vehicleTypeLabel(fr, Powertrain.diesel, BodyStyle.unknown),
      'Diesel',
    );
  });

  test('every enum value has a label in both languages', () {
    for (final l10n in [en, fr]) {
      for (final v in ServiceKey.values) {
        expect(serviceTileLabel(l10n, v), isNotEmpty);
        expect(serviceHistoryLabel(l10n, v), isNotEmpty);
      }
      for (final v in ReminderStateKind.values) {
        expect(reminderStateLabel(l10n, v), isNotEmpty);
      }
      for (final v in Powertrain.values) {
        expect(powertrainLabel(l10n, v), isNotEmpty);
      }
      for (final v in BodyStyle.values) {
        expect(bodyStyleLabel(l10n, v), isNotEmpty);
      }
      for (final v in SourceMarket.values) {
        expect(sourceMarketLabel(l10n, v), isNotEmpty);
      }
      for (final v in DrivingCondition.values) {
        expect(drivingConditionLabel(l10n, v), isNotEmpty);
      }
    }
  });

  test("odometer errors keep each screen's English wording", () {
    expect(
      odometerErrorText(en, OdometerInputError.outOfRange),
      'Enter whole kilometres from 0 to 1,000,000',
    );
    expect(
      odometerErrorText(en, OdometerInputError.outOfRange, serviceLog: true),
      'Enter a number between 0 and 1 000 000 km.',
    );
    expect(
      odometerErrorText(fr, OdometerInputError.negative),
      isNot(odometerErrorText(en, OdometerInputError.negative)),
    );
    for (final e in OdometerInputError.values) {
      expect(odometerErrorText(fr, e), isNotEmpty);
      expect(odometerErrorText(fr, e, serviceLog: true), isNotEmpty);
    }
  });
}
