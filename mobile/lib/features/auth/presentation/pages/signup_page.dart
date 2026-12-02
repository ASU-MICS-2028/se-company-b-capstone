import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/widgets/design_system.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/auth_top_bar.dart';
import '../widgets/phone_country_chip.dart';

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
  PhoneCountryOption _selectedCountry = PhoneCountryOption.ghana;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final rawContact = _contactController.text.trim();
    final isEmail = rawContact.contains('@');

    String? email;
    String? phone;
    if (isEmail) {
      email = rawContact;
    } else {
      phone = _formatPhoneForSubmit(rawContact);
    }

    context.read<AuthBloc>().add(
      AuthRegisterSubmitted(
        fullName: _nameController.text.trim(),
        email: email,
        phone: phone,
        phoneCountry: _selectedCountry.isoCode == 'OTHER'
            ? 'GH'
            : _selectedCountry.isoCode,
        password: _passwordController.text,
      ),
    );
  }

  String _formatPhoneForSubmit(String input) {
    final compact = input.replaceAll(RegExp(r'[\s\-.()]'), '');
    if (compact.startsWith('+') || compact.startsWith('00')) {
      return input;
    }
    if (compact.startsWith('0') && _selectedCountry.isoCode == 'GH') {
      // Backend normalises GH local numbers with phone_country="GH" (AT-US01-3).
      return input;
    }
    if (_selectedCountry.isoCode != 'OTHER') {
      final stripped = compact.startsWith('0') ? compact.substring(1) : compact;
      return '${_selectedCountry.dialCode}$stripped';
    }
    return input;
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
        child: BlocBuilder<AuthBloc, AuthState>(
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
                    Image.asset(
                      Theme.of(context).brightness == Brightness.dark
                          ? 'assets/images/autocare_mark_on_dark.png'
                          : 'assets/images/autocare_mark.png',
                      width: 44,
                      height: 44,
                      filterQuality: FilterQuality.medium,
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text('Create an account', style: AppTypography.h1(c.ink)),
                    const SizedBox(height: 6),
                    Text(
                      'We only ask for what we need.',
                      style: AppTypography.small(c.muted),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (state is AuthFailureState) ...[
                      AppBanner(
                        type: AppBannerType.error,
                        message: state.message,
                        actionLabel: state.isAccountExists ? 'Log in' : null,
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
                    const SizedBox(height: AppSpacing.base),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Email or phone number',
                          style: AppTypography.label(c.ink),
                        ),
                        PhoneCountryChip(
                          selected: _selectedCountry,
                          onSelected: (option) {
                            setState(() => _selectedCountry = option);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: const Key('signup_contact_field'),
                      controller: _contactController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      enabled: !isSubmitting,
                      style: AppTypography.body(c.ink),
                      onChanged: (_) => _clearErrorIfNeeded(state),
                      decoration: const InputDecoration(
                        hintText: 'ama@example.com or 024 123 4567',
                      ),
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
                    const SizedBox(height: 6),
                    Text(
                      'Phones start with +233, e.g. +233 24 123 4567 or 024 123 4567',
                      style: AppTypography.small(c.muted),
                    ),
                    const SizedBox(height: AppSpacing.base),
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
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: 'Create account',
                      isLoading: isSubmitting,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Center(
                      child: TextButton(
                        onPressed: isSubmitting
                            ? null
                            : () => context.go(AppRoutes.login),
                        child: Text.rich(
                          TextSpan(
                            style: AppTypography.small(c.muted),
                            children: [
                              const TextSpan(text: 'Already registered? '),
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
