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

/// A1 · Log in & A2 · Wrong details (Figma `48:342`).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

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
        title: Text('Reset your password', style: AppTypography.h2(c.ink)),
        content: Text(
          'Self-service password reset is coming soon. For help accessing your account, contact Nkenten support with the email or phone number you registered with.',
          style: AppTypography.small(c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Got it', style: AppTypography.label(c.accent)),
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
          listenWhen: (prev, next) =>
              next is AuthFailureState && prev != next,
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
                    AuthTopBar(onBack: _onBack),
                    const SizedBox(height: AppSpacing.xl),
                    SvgPicture.asset(
                      'assets/images/logo_mark_colour.svg',
                      width: 40,
                      height: 40,
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text('Welcome back', style: AppTypography.h1(c.ink)),
                    const SizedBox(height: AppSpacing.lg),
                    if (state is AuthFailureState) ...[
                      AppBanner(
                        type: AppBannerType.error,
                        message: state.message,
                      ),
                      const SizedBox(height: AppSpacing.base),
                    ],
                    AppTextField(
                      key: const Key('login_identifier_field'),
                      label: 'Email or phone number',
                      controller: _loginController,
                      hintText: 'ama@example.com or 024 123 4567',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !isSubmitting,
                      onChanged: (_) => _clearErrorIfNeeded(state),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter your email or phone number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.base),
                    AppTextField(
                      key: const Key('login_password_field'),
                      label: 'Password',
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      enabled: !isSubmitting,
                      onChanged: (_) => _clearErrorIfNeeded(state),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Show password'
                            : 'Hide password',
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
                          return 'Enter your password';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: 'Log in',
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
                          'Forgot your password?',
                          style: AppTypography.label(c.accent),
                        ),
                      ),
                    ),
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
                              const TextSpan(text: 'New here? '),
                              TextSpan(
                                text: 'Create an account',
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
                        'Mechanic? Nkenten sets up your account. Use the link we texted you.',
                        textAlign: TextAlign.center,
                        style: AppTypography.caption(c.muted),
                      ),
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

  void _clearErrorIfNeeded(AuthState state) {
    if (state is AuthFailureState) {
      context.read<AuthBloc>().add(const AuthErrorCleared());
    }
  }
}
