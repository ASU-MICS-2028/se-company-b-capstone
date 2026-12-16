import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/widgets/design_system.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/auth_top_bar.dart';
import '../../../../l10n/l10n.dart';
import '../../../../l10n/failure_messages.dart';

/// A1 · Log in & A2 · Wrong details (Figma `48:342`).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.forMechanics = false, this.onOpenInvite});

  /// The mechanic app's log-in: its first screen, so no back button, and no
  /// sign-up or "Mechanic?" note, since Nkenten creates mechanic accounts.
  final bool forMechanics;

  /// Opens M0 (set up with the code Nkenten texted). Only the mechanic app
  /// passes it, so only its log-in shows the link.
  final VoidCallback? onOpenInvite;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _triggerShake() {
    setState(() => _shakeTrigger++);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      _triggerShake();
      return;
    }
    context.read<AuthBloc>().add(
      AuthLoginSubmitted(
        login: _loginController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  void _onBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.auth);
    }
  }

  void _showForgotPasswordDialog() {
    final c = context.colors;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(
          context.l10n.loginResetTitle,
          style: AppTypography.h2(c.ink),
        ),
        content: Text(
          context.l10n.loginResetBody,
          style: AppTypography.small(c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              context.l10n.commonGotIt,
              style: AppTypography.label(c.accent),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (prev, next) => next is AuthFailureState && prev != next,
          listener: (context, state) => _triggerShake(),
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
                    AuthTopBar(onBack: widget.forMechanics ? null : _onBack),
                    const SizedBox(height: AppSpacing.xl),
                    SvgPicture.asset(
                      'assets/images/logo_mark_colour.svg',
                      width: 40,
                      height: 40,
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(
                      context.l10n.loginWelcomeBack,
                      style: AppTypography.h1(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (state is AuthFailureState) ...[
                      AppBanner(
                        type: AppBannerType.error,
                        message: failureMessage(context.l10n, state.failure),
                      ),
                      const SizedBox(height: AppSpacing.base),
                    ],
                    AppTextField(
                      key: const Key('login_identifier_field'),
                      label: context.l10n.authEmailOrPhone,
                      controller: _loginController,
                      hintText: context.l10n.loginContactHint,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !isSubmitting,
                      onChanged: (_) => _clearErrorIfNeeded(state),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return context.l10n.loginEnterContact;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.base),
                    AppTextField(
                      key: const Key('login_password_field'),
                      label: context.l10n.authPassword,
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      enabled: !isSubmitting,
                      onChanged: (_) => _clearErrorIfNeeded(state),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? context.l10n.authShowPassword
                            : context.l10n.authHidePassword,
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
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return context.l10n.loginEnterPassword;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: context.l10n.authLogIn,
                      isLoading: isSubmitting,
                      shakeTrigger: _shakeTrigger,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: TextButton(
                        onPressed: isSubmitting
                            ? null
                            : _showForgotPasswordDialog,
                        child: Text(
                          context.l10n.loginForgotPassword,
                          style: AppTypography.label(c.accent),
                        ),
                      ),
                    ),
                    if (!widget.forMechanics) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Center(
                        child: TextButton(
                          onPressed: isSubmitting
                              ? null
                              : () => context.go(AppRoutes.signup),
                          child: Text.rich(
                            TextSpan(
                              style: AppTypography.small(c.muted),
                              children: [
                                TextSpan(text: context.l10n.loginNewHere),
                                TextSpan(
                                  text: context.l10n.authCreateAccountTitle,
                                  style: AppTypography.label(c.accent),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: Text(
                          context.l10n.loginMechanicNote,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(c.muted),
                        ),
                      ),
                    ],
                    // M0: a mechanic's first log-in starts from the code
                    // Nkenten texted them (D-015).
                    if (widget.onOpenInvite != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Center(
                        child: TextButton(
                          key: const Key('login_invite_link'),
                          onPressed: isSubmitting ? null : widget.onOpenInvite,
                          child: Text.rich(
                            TextSpan(
                              style: AppTypography.small(c.muted),
                              children: [
                                TextSpan(text: context.l10n.loginInviteLead),
                                TextSpan(
                                  text: context.l10n.loginMechanicCodeLink,
                                  style: AppTypography.label(c.accent),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _clearErrorIfNeeded(AuthState state) {
    if (state is AuthFailureState) {
      context.read<AuthBloc>().add(const AuthErrorCleared());
    }
  }
}
