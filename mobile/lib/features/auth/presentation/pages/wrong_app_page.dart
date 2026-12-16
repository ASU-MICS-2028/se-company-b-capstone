import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../l10n/l10n.dart';

/// Shown when someone signs in to the other app: a mechanic in the driver app,
/// or a driver in the mechanic app. Drivers and mechanics each have their own
/// app (`mobile/` and `mechanic/`), and the server still checks every role.
class WrongAppPage extends StatelessWidget {
  const WrongAppPage({
    super.key,
    required this.title,
    required this.body,
    required this.onLogOut,
  });

  final String title;
  final String body;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SvgPicture.asset(
                  'assets/images/logo_mark_colour.svg',
                  width: 40,
                  height: 40,
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.h1(c.ink),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                body,
                textAlign: TextAlign.center,
                style: AppTypography.body(c.muted),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: context.l10n.accountLogOut,
                variant: AppButtonVariant.secondary,
                onPressed: onLogOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
