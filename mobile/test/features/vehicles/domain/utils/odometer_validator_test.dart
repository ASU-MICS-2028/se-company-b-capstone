import 'package:autocare_mobile/core/validation/odometer_input_error.dart';
import 'package:autocare_mobile/features/vehicles/domain/utils/odometer_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OdometerValidator (D-002, AT-US02-3a/3b/3c)', () {
    test('AT-US02-3a: rejects negative odometer', () {
      expect(OdometerValidator.validate('-5'), OdometerInputError.negative);
      expect(OdometerValidator.parse('-5'), isNull);
    });

    test('AT-US02-3b: rejects blank odometer', () {
      expect(OdometerValidator.validate(''), OdometerInputError.empty);
      expect(OdometerValidator.validate('   '), OdometerInputError.empty);
    });

    test('AT-US02-3c: rejects > 1,000,000 and decimal inputs', () {
      expect(
        OdometerValidator.validate('1000001'),
        OdometerInputError.outOfRange,
      );
      expect(
        OdometerValidator.validate('1.5'),
        OdometerInputError.notWholeNumber,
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
