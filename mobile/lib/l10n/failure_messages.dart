import '../core/error/failures.dart';
import 'gen/app_localizations.dart';

/// The message to show for [failure] in the user's language.
///
/// The backend writes its messages in English, so English users see them as
/// sent. Other languages get a translation chosen by the error code, or a
/// generic message for codes the app doesn't know yet.
String failureMessage(AppLocalizations l10n, Failure failure) {
  if (l10n.localeName == 'en' && failure.message.trim().isNotEmpty) {
    return failure.message;
  }
  if (failure is NetworkFailure) return l10n.errorNetwork;
  return switch (failure.code) {
    'account_exists' => _accountExists(l10n, failure),
    'cannot_snooze_overdue' => l10n.errorCannotSnoozeOverdue,
    'forbidden' => l10n.errorForbidden,
    'future_date' => l10n.errorFutureDate,
    'future_reading' => l10n.errorFutureReading,
    'incorrect_password' => l10n.accountDeletionWrongPassword,
    'invalid_credentials' => l10n.errorInvalidCredentials,
    'listing_paused' => l10n.errorListingPaused,
    'not_a_minder_vehicle' => l10n.errorNotAMinderVehicle,
    'not_found' => l10n.errorNotFound,
    'request_closed' => l10n.errorRequestClosed,
    'snooze_too_long' => l10n.errorSnoozeTooLong,
    'unauthorized' => l10n.errorUnauthorized,
    'unknown_catalogue_id' => l10n.errorUnknownCatalogueId,
    'unsupported_service' => l10n.errorUnsupportedService,
    'unknown_neighbourhood' => l10n.errorUnknownNeighbourhood,
    'validation_error' => l10n.errorValidation,
    'no_service_selected' => l10n.errorNoServiceSelected,
    'missing_make_model' => l10n.errorMissingMakeModel,
    'year_out_of_range' => _yearOutOfRange(l10n, failure),
    'snooze_date_in_past' => l10n.errorSnoozeDateInPast,
    'missing_dashboard_code' => l10n.errorMissingDashboardCode,
    'location_off' => l10n.errorLocationOff,
    'location_denied' => l10n.errorLocationDenied,
    'location_blocked' => l10n.errorLocationBlocked,
    'location_timeout' || 'location_error' => l10n.errorLocationNotFound,
    _ => l10n.errorGeneric,
  };
}

String _yearOutOfRange(AppLocalizations l10n, Failure failure) {
  final details = failure is ValidationFailure ? failure.details : null;
  final latest = details is Map ? details['latest'] : null;
  return l10n.errorYearOutOfRange('${latest ?? DateTime.now().year + 1}');
}

String _accountExists(AppLocalizations l10n, Failure failure) {
  final details = failure is ValidationFailure ? failure.details : null;
  final field = details is Map ? details['field'] : null;
  return field == 'phone'
      ? l10n.errorAccountExistsPhone
      : l10n.errorAccountExistsEmail;
}
