import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/features/auth/data/verification_api.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final fr = lookupAppLocalizations(const Locale('fr'));

  ApiException api(String code, {Object? details}) => ApiException(
    statusCode: 400,
    code: code,
    message: 'Server says no.',
    details: details,
  );

  test('a wrong code says how many tries are left, in each language', () {
    final e = api('invalid_code', details: {'tries_left': 1});
    expect(codeErrorMessage(en, e), "That code isn't right. 1 try left.");
    expect(codeErrorMessage(fr, e), contains('1 essai'));
    expect(codeErrorMessage(en, api('invalid_code')), en.authCodeWrong);
  });

  test('unknown codes keep the server text in English only', () {
    expect(codeErrorMessage(en, api('rate_limited')), 'Server says no.');
    expect(codeErrorMessage(fr, api('rate_limited')), fr.errorGeneric);
  });
}
