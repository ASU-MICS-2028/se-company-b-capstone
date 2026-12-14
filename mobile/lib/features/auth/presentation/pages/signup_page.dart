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

/// A3 · Sign up & A4 · Account exists (Figma `48:399`).
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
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

    final rawContact = _contactController.text.trim();
    final isEmail = rawContact.contains('@');

    context.read<AuthBloc>().add(
      AuthRegisterSubmitted(
        fullName: _nameController.text.trim(),
        email: isEmail ? rawContact : null,
        phone: isEmail ? null : rawContact,
        phoneCountry: 'GH',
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

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.base,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - AppSpacing.xl * 2,
                    ),
                    child: IntrinsicHeight(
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
                            const SizedBox(height: 14),
                            Text(
                              'Create an account',
                              style: AppTypography.h1(c.ink),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'We only ask for what we need.',
                              style: AppTypography.small(c.muted),
                            ),
                            const SizedBox(height: 18),
                            if (state is AuthFailureState) ...[
                              AppBanner(
                                type: AppBannerType.error,
                                message: state.message,
                                actionLabel: state.isAccountExists
                                    ? 'Log in'
                                    : null,
                                onAction: state.isAccountExists
                                    ? () => context.go(AppRoutes.login)
                                    : null,
                              ),
                              const SizedBox(height: AppSpacing.base),
                            ],
                            AppTextField(
                              key: const Key('signup_name_field'),
                              label: 'Your name',
                              controller: _nameController,
                              hintText: 'Ama Mensah',
                              textInputAction: TextInputAction.next,
                              enabled: !isSubmitting,
                              onChanged: (_) => _clearErrorIfNeeded(state),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your name';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              key: const Key('signup_contact_field'),
                              label: 'Email or phone number',
                              controller: _contactController,
                              hintText: 'ama@example.com',
                              helperText:
                                  'e.g. 024 123 4567 or +233 24 123 4567',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              enabled: !isSubmitting,
                              onChanged: (_) => _clearErrorIfNeeded(state),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return 'Enter an email or phone number';
                                }
                                if (trimmed.contains('@')) {
                                  final emailOk = RegExp(
                                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                  ).hasMatch(trimmed);
                                  if (!emailOk) {
                                    return 'Enter a valid email address';
                                  }
                                } else {
                                  final digits = trimmed.replaceAll(
                                    RegExp(r'[^0-9]'),
                                    '',
                                  );
                                  if (digits.length < 8) {
                                    return 'Enter a valid phone number';
                                  }
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              key: const Key('signup_password_field'),
                              label: 'Password',
                              controller: _passwordController,
                              helperText: 'At least 8 characters',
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
                                if (value == null || value.length < 8) {
                                  return 'Password must be at least 8 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            AppButton(
                              label: 'Create account',
                              isLoading: isSubmitting,
                              shakeTrigger: _shakeTrigger,
                              onPressed: _submit,
                            ),
                            const Spacer(),
                            const SizedBox(height: AppSpacing.base),
                            Center(
                              child: TextButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () => context.go(AppRoutes.login),
                                child: Text.rich(
                                  TextSpan(
                                    style: AppTypography.small(c.muted),
                                    children: [
                                      const TextSpan(
                                        text: 'Already registered? ',
                                      ),
                                      TextSpan(
                                        text: 'Log in',
                                        style: AppTypography.label(c.accent),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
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
