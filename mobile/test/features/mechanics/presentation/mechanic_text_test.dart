import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/presentation/utils/mechanic_text.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  final now = DateTime.utc(2026, 11, 23, 9);
  final en = lookupAppLocalizations(const Locale('en'));
  final fr = lookupAppLocalizations(const Locale('fr'));

  setUpAll(() => initializeDateFormatting());

  test('distanceLine shows one decimal, as approximate', () {
    expect(distanceLine(en, 'Labone', 1.7), 'Labone · about 1.7 km');
    expect(distanceLine(en, 'Osu', 0), 'Osu · about 0.0 km');
  });

  group('availabilityLine', () {
    test('shows a current report with its age', () {
      expect(
        availabilityLine(
          en,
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
          en,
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
          en,
          const Availability(status: AvailabilityStatus.unknown),
          now,
        ),
        'Availability unknown',
      );
    });
  });

  test('notCheckedLabel names the service in lower case', () {
    expect(
      notCheckedLabel(en, 1, 'Brake service'),
      '1 not checked for brake service',
    );
  });

  group('profile (F7, F10)', () {
    test('serviceAreaLine drops ".0" from whole numbers', () {
      expect(serviceAreaLine(en, 'Osu', 10), 'Osu · works within 10 km');
      expect(serviceAreaLine(en, 'Osu', 12.5), 'Osu · works within 12.5 km');
    });

    test('a current report says it is not an arrival time', () {
      expect(
        profileAvailabilityLine(
          en,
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
          en,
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
        assessedByLine(en, DateTime(2026, 11, 15)),
        'Assessed 15 Nov 2026 by a Nkenten assessor.',
      );
      expect(moreSkillsLabel(en, 1), '1 more skill, not checked');
      expect(moreSkillsLabel(en, 3), '3 more skills, not checked');
    });
  });

  group('French', () {
    test('distances use a decimal comma', () {
      expect(distanceLine(fr, 'Labone', 1.7), 'Labone · environ 1,7 km');
      expect(
        serviceAreaLine(fr, 'Osu', 12.5),
        'Osu · intervient dans un rayon de 12,5 km',
      );
    });

    test('availability and its age read in French', () {
      expect(
        availabilityLine(
          fr,
          Availability(
            status: AvailabilityStatus.available,
            reportedAt: DateTime.utc(2026, 11, 23, 7),
          ),
          now,
        ),
        'Disponible · signalé il y a 2 h',
      );
      expect(
        profileAvailabilityLine(
          fr,
          const Availability(status: AvailabilityStatus.unknown),
          now,
        ),
        'Disponibilité inconnue. Appelez avant de vous déplacer.',
      );
    });

    test('dates and counts', () {
      expect(
        assessedByLine(fr, DateTime(2026, 11, 15)),
        'Évalué le 15 nov. 2026 par un évaluateur Nkenten.',
      );
      expect(moreSkillsLabel(fr, 1), '1 autre compétence, non vérifiée');
      expect(moreSkillsLabel(fr, 3), '3 autres compétences, non vérifiées');
    });
  });
}
