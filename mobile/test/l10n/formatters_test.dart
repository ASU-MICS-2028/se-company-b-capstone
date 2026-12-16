import 'package:autocare_mobile/l10n/formatters.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  test('display dates follow the language', () {
    final date = DateTime(2026, 11, 27);
    expect(formatDisplayDate(const Locale('en'), date), '27 Nov 2026');
    expect(formatDisplayDate(const Locale('fr'), date), '27 nov. 2026');
  });

  test('short dates follow the language', () {
    final date = DateTime(2026, 11, 21);
    expect(formatShortDate(const Locale('en'), date), '21 Nov');
    expect(formatShortDate(const Locale('fr'), date), '21 nov.');
  });

  test('day counts use French plural rules (0 and 1 are singular)', () {
    final fr = lookupAppLocalizations(const Locale('fr'));
    expect(fr.commonDays(0), '0 jour');
    expect(fr.commonDays(1), '1 jour');
    expect(fr.commonDays(2), '2 jours');
  });

  test('day counts in English', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.commonDays(1), '1 day');
    expect(en.commonDays(2), '2 days');
  });
}
