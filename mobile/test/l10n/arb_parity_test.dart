import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readArb(String locale) {
  final file = File('lib/l10n/app_$locale.arb');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

final _placeholder = RegExp(r'\{(\w+)[,}]');

Set<String> _placeholders(String message) =>
    _placeholder.allMatches(message).map((m) => m.group(1)!).toSet();

void main() {
  late Map<String, dynamic> en;
  late Map<String, dynamic> fr;

  setUpAll(() {
    en = _readArb('en');
    fr = _readArb('fr');
  });

  test('every English key has a French translation and vice versa', () {
    final enKeys = _messageKeys(en);
    final frKeys = _messageKeys(fr);
    expect(enKeys.difference(frKeys), isEmpty, reason: 'missing in fr');
    expect(frKeys.difference(enKeys), isEmpty, reason: 'missing in en');
  });

  test('no French translation is empty', () {
    for (final key in _messageKeys(fr)) {
      expect((fr[key] as String).trim(), isNotEmpty, reason: key);
    }
  });

  test('placeholders match between English and French', () {
    for (final key in _messageKeys(en)) {
      expect(
        _placeholders(fr[key] as String),
        _placeholders(en[key] as String),
        reason: key,
      );
    }
  });
}
