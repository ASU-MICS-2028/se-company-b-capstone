import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:autocare_mobile/core/widgets/design_system.dart';
import 'package:autocare_mobile/l10n/failure_messages.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:autocare_mobile/features/auth/presentation/widgets/auth_top_bar.dart';

import '../../../../app/mechanic_router.dart';

/// M0 · Sign-in code and password (Figma `73:776`, D-015).
///
/// Nkenten adds the listing and texts the owner a one-time code. They type
/// it here with a new password; the account is created and they land on
/// My listing, because their token says `mechanic`.
class InviteCodePage extends StatefulWidget {
  const InviteCodePage({super.key});

  @override
  State<InviteCodePage> createState() => _InviteCodePageState();
}

class _InviteCodePageState extends State<InviteCodePage> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _shakeTrigger++);
      return;
    }
    context.read<AuthBloc>().add(
      AuthInviteAccepted(
        code: _codeController.text,
        password: _passwordController.text,
      ),
    );
  }

  void _onBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(MechanicRoutes.login);
    }
  }

  void _clearError(AuthState state) {
    if (state is AuthFailureState) {
      context.read<AuthBloc>().add(const AuthErrorCleared());
    }
  }

  /// The invite routes answer 404 for a wrong code and 410 for a used or
  /// expired one; both need wording a generic message can't give.
  static String _message(AppLocalizations l10n, AuthFailureState state) {
    return switch (state.code) {
      'not_found' => l10n.inviteWrongCode,
      'invite_expired' => l10n.inviteExpired,
      'account_exists' => l10n.inviteAccountExists,
      _ => failureMessage(l10n, state.failure),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (prev, next) => next is AuthFailureState && prev != next,
          listener: (context, state) => setState(() => _shakeTrigger++),
          builder: (context, state) {
            final isSubmitting = state is AuthSubmitting;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AuthTopBar(onBack: _onBack),
                    const SizedBox(height: AppSpacing.xl),
                    SvgPicture.asset(
                      'assets/images/logo_mark_colour.svg',
                      width: 40,
                      height: 40,
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(l10n.inviteTitle, style: AppTypography.h1(c.ink)),
                    const SizedBox(height: AppSpacing.md),
                    Text(l10n.inviteBody, style: AppTypography.small(c.muted)),
                    const SizedBox(height: AppSpacing.lg),
                    if (state is AuthFailureState) ...[
                      AppBanner(
                        type: AppBannerType.error,
                        message: _message(l10n, state),
                      ),
                      const SizedBox(height: AppSpacing.base),
                    ],
                    AppTextField(
                      key: const Key('invite_code_field'),
                      label: l10n.inviteCodeLabel,
                      controller: _codeController,
                      hintText: 'K7QM-2XWD-9HNP', // l10n-ignore
                      helperText: l10n.inviteCodeHelper,
                      textInputAction: TextInputAction.next,
                      enabled: !isSubmitting,
                      onChanged: (_) => _clearError(state),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? l10n.inviteCodeRequired
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.base),
                    AppTextField(
                      key: const Key('invite_password_field'),
                      label: l10n.inviteNewPassword,
                      controller: _passwordController,
                      helperText: l10n.authPasswordHelper,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      enabled: !isSubmitting,
                      onChanged: (_) => _clearError(state),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? l10n.authShowPassword
                            : l10n.authHidePassword,
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: c.muted,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      validator: (value) => value == null || value.length < 8
                          ? l10n.authPasswordTooShort
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: l10n.inviteSubmit,
                      isLoading: isSubmitting,
                      shakeTrigger: _shakeTrigger,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
