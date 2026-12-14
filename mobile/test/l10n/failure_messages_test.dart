import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/l10n/failure_messages.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final fr = lookupAppLocalizations(const Locale('fr'));

  const knownCodes = [
    'account_exists',
    'cannot_snooze_overdue',
    'forbidden',
    'future_date',
    'future_reading',
    'invalid_credentials',
    'not_a_minder_vehicle',
    'not_found',
    'snooze_too_long',
    'unauthorized',
    'unknown_catalogue_id',
    'unsupported_service',
    'validation_error',
    'unknown_neighbourhood',
    'no_service_selected',
    'missing_make_model',
    'year_out_of_range',
    'snooze_date_in_past',
    'missing_dashboard_code',
  ];

  test('no connection gets the translated network message', () {
    expect(failureMessage(fr, const NetworkFailure()), fr.errorNetwork);
  });

  test('every known code has its own translated message', () {
    for (final code in knownCodes) {
      final message = failureMessage(fr, ServerFailure('x', code: code));
      expect(message, isNot(fr.errorGeneric), reason: code);
      expect(message, isNotEmpty, reason: code);
    }
  });

  test('account_exists names the phone when the phone is taken', () {
    const failure = ValidationFailure(
      'An account with this phone number exists',
      code: 'account_exists',
      details: {'field': 'phone'},
    );
    expect(
      failureMessage(fr, failure),
      'Un compte existe déjà avec ce numéro de téléphone',
    );
  });

  test('an unknown code in French gets the generic French message', () {
    final message = failureMessage(
      fr,
      const ServerFailure('Brand new problem', code: 'brand_new_code'),
    );
    expect(message, fr.errorGeneric);
  });

  test('an unknown code in English keeps the server wording', () {
    final message = failureMessage(
      en,
      const ServerFailure('Brand new problem', code: 'brand_new_code'),
    );
    expect(message, 'Brand new problem');
  });

  test('an empty server message never reaches the user', () {
    expect(
      failureMessage(en, const ServerFailure('', code: 'brand_new_code')),
      en.errorGeneric,
    );
  });

  test('year_out_of_range names the latest allowed year', () {
    const failure = ValidationFailure(
      'x',
      code: 'year_out_of_range',
      details: {'latest': 2027},
    );
    expect(failureMessage(fr, failure), contains('2027'));
  });

  test('location failures are explained in French by code', () {
    final frL10n = lookupAppLocalizations(const Locale('fr'));
    expect(
      failureMessage(
        frL10n,
        const LocationFailure('Location is off.', code: 'location_denied'),
      ),
      'Nkenten ne peut pas utiliser votre position. '
      'Saisissez plutôt votre quartier.',
    );
    expect(
      failureMessage(
        frL10n,
        const LocationFailure('Timed out.', code: 'location_timeout'),
      ),
      "Nous n'avons pas pu trouver votre position. "
      'Saisissez plutôt votre quartier.',
    );
  });
}
