import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/comfort/comfort_settings_sheet.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// A0 · Welcome screen (Figma `48:68`).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120B06),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/welcome_hero.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF1A2527)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.28, 0.50, 0.65, 1.0],
                colors: [
                  Color(0xE0120B06),
                  Color(0xB8120B06),
                  Color(0x00120B06),
                  Color(0x14120B06),
                  Color(0xE6120B06),
                ],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Scales down rather than overflowing on a
                                // narrow phone with Larger text on.
                                const Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: _BrandLockup(),
                                  ),
                                ),
                                ComfortChipButton(
                                  onDarkOverlay: true,
                                  onPressed: () =>
                                      showComfortSettingsSheet(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              context.l10n.welcomeHeadline,
                              style: TextStyle(
                                fontFamily: AppTypography.displayFont,
                                fontSize: 34,
                                height: 40 / 34,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              context.l10n.welcomeSubtitle,
                              style: AppTypography.body(
                                Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: AppSpacing.xl),
                            _GetStartedPill(
                              onPressed: () => context.push(AppRoutes.signup),
                            ),
                            const SizedBox(height: AppSpacing.base),
                            Center(
                              child: TextButton(
                                onPressed: () => context.push(AppRoutes.login),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  minimumSize: Size(48, 44),
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    style: AppTypography.small(
                                      Colors.white.withValues(alpha: 0.9),
                                    ),
                                    children: [
                                      TextSpan(
                                        text:
                                            context.l10n.authAlreadyRegistered,
                                      ),
                                      TextSpan(
                                        text: context.l10n.authLogIn,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          decoration: TextDecoration.underline,
                                          decorationColor: Colors.white,
                                        ),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/images/logo_mark_colour.svg',
          width: 32,
          height: 32,
        ),
        const SizedBox(width: 10),
        const Text(
          'NKENTEN', // l10n-ignore: brand
          style: TextStyle(
            fontFamily: AppTypography.displayFont,
            fontSize: 20,
            letterSpacing: 2.4,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 1,
          height: 16,
          color: Colors.white.withValues(alpha: 0.4),
        ),
        const SizedBox(width: 10),
        const Text(
          'AutoCare', // l10n-ignore: brand
          style: TextStyle(
            fontFamily: AppTypography.bodyFont,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _GetStartedPill extends StatelessWidget {
  const _GetStartedPill({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: AppShadows.float,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            onPressed();
          },
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.directions_car_filled_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        context.l10n.welcomeGetStarted,
                        style: TextStyle(
                          fontFamily: AppTypography.bodyFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                  const Text(
                    '›››',
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFont,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
