import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/mechanic_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 11, 23, 9);

  test('displayName drops the DEMO prefix (the tag shows it)', () {
    expect(displayName('DEMO - Kojo Auto Works'), 'Kojo Auto Works');
    expect(displayName('Adabraka Brake Clinic'), 'Adabraka Brake Clinic');
  });

  test('initials use the first two words and skip symbols', () {
    expect(initials('DEMO - Kojo Auto Works'), 'KA');
    expect(initials('Labone Brake & Tyre'), 'LB');
    expect(initials('Kwame'), 'K');
  });

  test('distanceLine shows one decimal, as approximate', () {
    expect(distanceLine('Labone', 1.7), 'Labone · about 1.7 km');
    expect(distanceLine('Osu', 0), 'Osu · about 0.0 km');
  });

  group('availabilityLine', () {
    test('shows a current report with its age', () {
      expect(
        availabilityLine(
          Availability(
            status: AvailabilityStatus.available,
            reportedAt: DateTime.utc(2026, 11, 23, 7),
          ),
          now,
        ),
        'Available · reported 2 h ago',
      );
    });

    test('never shows a stale report as current', () {
      expect(
        availabilityLine(
          Availability(
            status: AvailabilityStatus.unknown,
            reportedAt: DateTime.utc(2026, 11, 20, 9),
          ),
          now,
        ),
        'Availability unknown · last report 3 days ago',
      );
    });

    test('handles a mechanic who never reported', () {
      expect(
        availabilityLine(
          const Availability(status: AvailabilityStatus.unknown),
          now,
        ),
        'Availability unknown',
      );
    });
  });

  test('notCheckedLabel names the service in lower case', () {
    expect(
      notCheckedLabel(1, 'Brake service'),
      '1 not checked for brake service',
    );
  });
}
