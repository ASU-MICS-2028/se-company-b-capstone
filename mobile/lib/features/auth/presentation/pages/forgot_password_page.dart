import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/session/session_cubit.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';
import '../../data/verification_api.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/resend_timer.dart';

/// A9 · Reset password: phone or email, then the code and a new password. Success signs
/// this phone in and every other device out.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    super.key,
    required this.api,
    required this.onBack,
  });

  final VerificationApi api;

  /// Back from the first step. Each app returns to its own log-in; success
  /// needs no callback, since signing in makes the router move on.
  final VoidCallback onBack;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _login = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeStep = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  Future<void> _requestCode() async {
    if (_login.text.trim().isEmpty) {
      setState(() => _error = context.l10n.forgotEnterLogin);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.forgotPassword(_login.text);
      if (mounted) setState(() => _codeStep = true);
    } on Object catch (e) {
      if (mounted) setState(() => _error = codeErrorMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<int?> _resend() async {
    try {
      await widget.api.forgotPassword(_login.text);
      return 60;
    } on Object catch (e) {
      if (mounted) setState(() => _error = codeErrorMessage(context.l10n, e));
      return null;
    }
  }

  Future<void> _reset() async {
    if (_code.text.trim().length != 6) {
      setState(() => _error = context.l10n.authCodeEnterSix);
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _error = context.l10n.forgotPasswordTooShort);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await widget.api.resetPassword(
        login: _login.text,
        code: _code.text,
        password: _password.text,
      );
      if (!mounted) return;
      await context.read<SessionCubit>().signedIn(
        session.accessToken,
        refreshToken: session.refreshToken,
        firstName: session.user.firstName,
      );
    } on Object catch (e) {
      if (mounted) setState(() => _error = codeErrorMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _login.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthTopBar(
                  onBack: () => _codeStep
                      ? setState(() => _codeStep = false)
                      : widget.onBack(),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.forgotTitle, style: AppTypography.h1(c.ink)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _codeStep
                      ? l10n.forgotSent(_login.text.trim())
                      : l10n.forgotIntro,
                  style: AppTypography.body(c.muted),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_error != null) ...[
                  AppBanner(type: AppBannerType.error, message: _error!),
                  const SizedBox(height: AppSpacing.base),
                ],
                if (!_codeStep) ...[
                  AppTextField(
                    key: const Key('forgot_login_field'),
                    label: l10n.authEmailOrPhone,
                    controller: _login,
                    hintText: l10n.loginContactHint,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.username],
                    enabled: !_busy,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: l10n.forgotSendCode,
                    isLoading: _busy,
                    onPressed: _requestCode,
                  ),
                ] else ...[
                  AppTextField(
                    key: const Key('forgot_code_field'),
                    label: l10n.authCodeLabel,
                    controller: _code,
                    hintText: '123456',
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    enabled: !_busy,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  AppTextField(
                    key: const Key('forgot_password_field'),
                    label: l10n.forgotNewPassword,
                    controller: _password,
                    obscureText: _obscure,
                    helperText: l10n.authPasswordHelper,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !_busy,
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? l10n.authShowPassword
                          : l10n.authHidePassword,
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: c.muted,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: l10n.forgotSetPassword,
                    isLoading: _busy,
                    onPressed: _reset,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(child: ResendButton(onResend: _resend)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
