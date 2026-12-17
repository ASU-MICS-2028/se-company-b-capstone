import '../../../core/error/exceptions.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'models/auth_session_model.dart';
import 'models/user_model.dart';

/// Where a code went, as the API reports it (e.g. `+233 •••• 4567`).
class CodeSent {
  const CodeSent({required this.sentTo, required this.resendAfter});

  final String sentTo;
  final int resendAfter;
}

/// Sign-up codes and password reset (contract: Auth). Throws [ApiException] or
/// [NetworkException]; the screens turn those into messages.
class VerificationApi {
  const VerificationApi(this._api);

  final ApiClient _api;

  Future<UserModel> me() async => UserModel.fromJson(
    await _api.getJson('/api/v1/auth/me', authenticated: true),
  );

  Future<CodeSent> sendCode() async {
    final json =
        await _api.postJson(
              '/api/v1/auth/verify/send',
              body: const {},
              authenticated: true,
            )
            as Map<String, dynamic>;
    return CodeSent(
      sentTo: json['sent_to'] as String,
      resendAfter: (json['resend_after'] as num?)?.toInt() ?? 60,
    );
  }

  Future<void> verify(String code) => _api.postJson(
    '/api/v1/auth/verify',
    body: {'code': code.trim()},
    authenticated: true,
  );

  Future<void> forgotPassword(String login) => _api.postJson(
    '/api/v1/auth/password/forgot',
    body: {'login': login.trim()},
  );

  Future<AuthSessionModel> resetPassword({
    required String login,
    required String code,
    required String password,
  }) async => AuthSessionModel.fromJson(
    await _api.postJson(
          '/api/v1/auth/password/reset',
          body: {
            'login': login.trim(),
            'code': code.trim(),
            'password': password,
          },
        )
        as Map<String, dynamic>,
  );
}

/// One place for the wording of code errors, in the user's language. Like
/// failureMessage, English keeps the server's message for codes the app doesn't know.
String codeErrorMessage(AppLocalizations l10n, Object error) {
  if (error is NetworkException) return l10n.errorNetwork;
  if (error is ApiException) {
    switch (error.code) {
      case 'invalid_code':
        final left = error.details is Map
            ? (error.details! as Map)['tries_left']
            : null;
        return left is num
            ? l10n.authCodeWrongTriesLeft(left.toInt())
            : l10n.authCodeWrong;
      case 'code_expired':
        return l10n.authCodeExpired;
      default:
        return l10n.localeName == 'en' && error.message.trim().isNotEmpty
            ? error.message
            : l10n.errorGeneric;
    }
  }
  return l10n.errorGeneric;
}
