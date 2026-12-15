import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final fr = lookupAppLocalizations(const Locale('fr'));

  test('saved-service message reads for feminine service names', () {
    expect(
      fr.logSavedOne('Permutation des pneus'),
      'Entretien enregistré : Permutation des pneus.',
    );
  });

  test('one month is not "1 months"', () {
    expect(en.reminderEveryMonths(1), 'every month');
    expect(en.reminderEveryMonths(6), 'every 6 months');
    expect(fr.reminderEveryMonths(1), 'chaque mois');
    expect(fr.reminderEveryMonths(6), 'tous les 6 mois');
  });
}
