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

  group('profile (F7, F10)', () {
    test('serviceAreaLine drops ".0" from whole numbers', () {
      expect(serviceAreaLine('Osu', 10), 'Osu · works within 10 km');
      expect(serviceAreaLine('Osu', 12.5), 'Osu · works within 12.5 km');
    });

    test('a current report says it is not an arrival time', () {
      expect(
        profileAvailabilityLine(
          Availability(
            status: AvailabilityStatus.available,
            reportedAt: now.subtract(const Duration(hours: 2)),
          ),
          now,
        ),
        'Available · 2 h ago (not an arrival time)',
      );
    });

    test('unknown (or stale) availability asks the driver to call first', () {
      expect(
        profileAvailabilityLine(
          Availability(
            status: AvailabilityStatus.unknown,
            reportedAt: now.subtract(const Duration(days: 3)),
          ),
          now,
        ),
        'Availability unknown. Call before you go.',
      );
    });

    test('assessedByLine and moreSkillsLabel', () {
      expect(
        assessedByLine(DateTime(2026, 11, 15)),
        'Assessed 15 Nov 2026 by a Nkenten assessor.',
      );
      expect(moreSkillsLabel(1), '1 more skill, not checked');
      expect(moreSkillsLabel(3), '3 more skills, not checked');
    });
  });
}
