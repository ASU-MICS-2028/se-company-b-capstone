import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';
import '../../data/verification_api.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/resend_timer.dart';

/// A8 · Confirm your number: the 6-digit code from sign-up. The router opens this whenever
/// the session still needs its code, and moves on (A7 or the garage) once it's accepted.
class VerifyPage extends StatefulWidget {
  const VerifyPage({super.key, required this.api});

  final VerificationApi api;

  @override
  State<VerifyPage> createState() => _VerifyPageState();
}

class _VerifyPageState extends State<VerifyPage> {
  final _code = TextEditingController();
  String? _sentTo;
  String? _error;
  String? _info;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadContact();
  }

  Future<void> _loadContact() async {
    try {
      final user = await widget.api.me();
      if (!mounted) return;
      setState(() => _sentTo = _mask(user.phone, user.email));
    } on Object {
      // The generic wording below still works without it.
    }
  }

  static String? _mask(String? phone, String? email) {
    if (phone != null && phone.length > 7) {
      return '${phone.substring(0, 4)} •••• ${phone.substring(phone.length - 4)}';
    }
    if (email != null && email.contains('@')) {
      return '${email[0]}•••${email.substring(email.indexOf('@'))}';
    }
    return null;
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    if (code.length != 6) {
      setState(() => _error = context.l10n.authCodeEnterSix);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await widget.api.verify(code);
      if (mounted) context.read<SessionCubit>().markVerified();
    } on Object catch (e) {
      if (!mounted) return;
      if (e is ApiException && e.code == 'already_verified') {
        context.read<SessionCubit>().markVerified();
        return;
      }
      setState(() => _error = codeErrorMessage(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<int?> _resend() async {
    setState(() {
      _error = null;
      _info = null;
    });
    try {
      final sent = await widget.api.sendCode();
      if (!mounted) return null;
      _code.clear();
      setState(() {
        _sentTo = sent.sentTo;
        _info = context.l10n.verifyNewCodeSent(sent.sentTo);
      });
      return sent.resendAfter;
    } on Object catch (e) {
      if (!mounted) return null;
      setState(() => _error = codeErrorMessage(context.l10n, e));
      if (e is ApiException && e.details is Map) {
        return ((e.details! as Map)['retry_after'] as num?)?.toInt();
      }
      return null;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final where = _sentTo ?? l10n.verifySentToFallback;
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
                  onBack: () => context.read<SessionCubit>().signedOut(),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.verifyTitle, style: AppTypography.h1(c.ink)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.verifySentTo(where),
                  key: const Key('verify_sent_to'),
                  style: AppTypography.body(c.muted),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_error != null) ...[
                  AppBanner(type: AppBannerType.error, message: _error!),
                  const SizedBox(height: AppSpacing.base),
                ] else if (_info != null) ...[
                  AppBanner(type: AppBannerType.success, message: _info!),
                  const SizedBox(height: AppSpacing.base),
                ],
                AppTextField(
                  key: const Key('verify_code_field'),
                  label: l10n.authCodeLabel,
                  controller: _code,
                  hintText: '123456',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  enabled: !_busy,
                  onChanged: (v) {
                    if (v.length == 6) _submit();
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: l10n.verifyConfirm,
                  isLoading: _busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.md),
                Center(child: ResendButton(onResend: _resend)),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () => context.read<SessionCubit>().signedOut(),
                    child: Text(
                      l10n.verifyOtherAccount,
                      style: AppTypography.small(c.muted),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
