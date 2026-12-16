import 'package:autocare_mobile/core/validation/odometer_input_error.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_log_inputs.dart';
import 'package:autocare_mobile/features/service_logs/domain/validators/service_log_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 7);

  group('ServiceLogValidator.isFutureDate', () {
    test('allows today and past dates (AT-US04-3)', () {
      expect(ServiceLogValidator.isFutureDate(today, now: today), isFalse);
      expect(
        ServiceLogValidator.isFutureDate(DateTime(2026, 6, 1), now: today),
        isFalse,
      );
    });

    test('flags dates after today (D2e)', () {
      expect(
        ServiceLogValidator.isFutureDate(DateTime(2026, 12, 8), now: today),
        isTrue,
      );
    });
  });

  group('ServiceLogValidator.parseOptionalOdometer', () {
    test('allows empty input', () {
      final result = ServiceLogValidator.parseOptionalOdometer('   ');
      expect(result.value, isNull);
      expect(result.error, isNull);
    });

    test('parses formatted whole km', () {
      final result = ServiceLogValidator.parseOptionalOdometer('53 400');
      expect(result.value, 53400);
      expect(result.error, isNull);
    });

    test('rejects negative, decimal, and out-of-range values', () {
      expect(
        ServiceLogValidator.parseOptionalOdometer('-5').error,
        OdometerInputError.negative,
      );
      expect(
        ServiceLogValidator.parseOptionalOdometer('53400.5').error,
        OdometerInputError.notWholeNumber,
      );
      expect(
        ServiceLogValidator.parseOptionalOdometer('1000001').error,
        OdometerInputError.outOfRange,
      );
    });
  });

  group('ServiceLogValidator.checkOdometerAgainstLatest', () {
    test('flags lower mileage on same or later date (D-001)', () {
      final reason = ServiceLogValidator.checkOdometerAgainstLatest(
        odometerKm: 45000,
        serviceDate: today,
        latestOdometerKm: 53000,
        latestReadingDate: DateTime(2026, 11, 21),
        now: today,
      );
      expect(reason, OdometerConfirmationReason.lowerThanLatest);
    });

    test('flags jump over 1,000 km/day (D-002)', () {
      final reason = ServiceLogValidator.checkOdometerAgainstLatest(
        odometerKm: 60000,
        serviceDate: today,
        latestOdometerKm: 53000,
        latestReadingDate: DateTime(2026, 12, 5), // 2 days -> max 2,000 km
        now: today,
      );
      expect(reason, OdometerConfirmationReason.unusualJump);
    });

    test(
      'allows backdated service at lower mileage without prompt (D-006)',
      () {
        final reason = ServiceLogValidator.checkOdometerAgainstLatest(
          odometerKm: 40000,
          serviceDate: DateTime(2026, 6, 1),
          latestOdometerKm: 48000,
          latestReadingDate: DateTime(2026, 11, 21),
          now: today,
        );
        expect(reason, isNull);
      },
    );
  });
}
