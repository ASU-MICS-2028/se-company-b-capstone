import 'package:autocare_mobile/features/vehicles/domain/utils/odometer_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OdometerValidator (D-002, AT-US02-3a/3b/3c)', () {
    test('AT-US02-3a: rejects negative odometer', () {
      expect(
        OdometerValidator.validate('-5'),
        "Odometer can't be negative",
      );
      expect(OdometerValidator.parse('-5'), isNull);
    });

    test('AT-US02-3b: rejects blank odometer', () {
      expect(
        OdometerValidator.validate(''),
        'Enter the odometer reading',
      );
      expect(
        OdometerValidator.validate('   '),
        'Enter the odometer reading',
      );
    });

    test('AT-US02-3c: rejects > 1,000,000 and decimal inputs', () {
      expect(
        OdometerValidator.validate('1000001'),
        'Enter whole kilometres from 0 to 1,000,000',
      );
      expect(
        OdometerValidator.validate('1.5'),
        'Enter whole kilometres from 0 to 1,000,000',
      );
    });

    test('accepts valid whole km boundaries with or without separators', () {
      expect(OdometerValidator.validate('0'), isNull);
      expect(OdometerValidator.parse('0'), 0);

      expect(OdometerValidator.validate('48 000'), isNull);
      expect(OdometerValidator.parse('48 000'), 48000);

      expect(OdometerValidator.validate('1,000,000'), isNull);
      expect(OdometerValidator.parse('1,000,000'), 1000000);
    });

    test('formatKm adds space thousands separator', () {
      expect(OdometerValidator.formatKm(0), '0');
      expect(OdometerValidator.formatKm(53000), '53 000');
      expect(OdometerValidator.formatKm(142300), '142 300');
      expect(OdometerValidator.formatKm(1000000), '1 000 000');
    });
  });
}
