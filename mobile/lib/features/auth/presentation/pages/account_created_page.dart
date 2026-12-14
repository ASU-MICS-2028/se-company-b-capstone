import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/comfort/comfort_cubit.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// A7 · Account created celebration screen (Figma `101:683`).
class AccountCreatedPage extends StatefulWidget {
  const AccountCreatedPage({super.key});

  @override
  State<AccountCreatedPage> createState() => _AccountCreatedPageState();
}

class _AccountCreatedPageState extends State<AccountCreatedPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  int _celebrationBeat = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..addListener(_onBurstTick);
    _scale = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    final reduceMotion = context.read<ComfortCubit>().state.reduceMotion;
    if (reduceMotion) {
      _controller.value = 1.0;
      AppHaptics.celebrateStep(2);
    } else {
      AppHaptics.celebrateStep(0);
      _celebrationBeat = 1;
      _controller.forward();
    }
  }

  void _onBurstTick() {
    if (_celebrationBeat == 1 && _controller.value >= 0.42) {
      _celebrationBeat = 2;
      AppHaptics.celebrateStep(1);
    } else if (_celebrationBeat == 2 && _controller.value >= 0.85) {
      _celebrationBeat = 3;
      AppHaptics.celebrateStep(2);
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onBurstTick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final firstName = context.select(
      (SessionCubit cubit) => cubit.state.firstName,
    );
    final reduceMotion = context.select(
      (ComfortCubit cubit) => cubit.state.reduceMotion,
    );

    final burst = SvgPicture.asset(
      'assets/images/success_burst.svg',
      width: 168,
      height: 168,
    );

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            children: [
              const Spacer(),
              if (reduceMotion)
                burst
              else
                ScaleTransition(scale: _scale, child: burst),
              const SizedBox(height: AppSpacing.xl),
              Text(
                firstName == null
                    ? context.l10n.accountCreatedTitleNoName
                    : context.l10n.accountCreatedTitle(firstName),
                textAlign: TextAlign.center,
                style: AppTypography.h1(c.ink),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.accountCreatedBody,
                textAlign: TextAlign.center,
                style: AppTypography.body(c.muted),
              ),
              const Spacer(),
              AppButton(
                label: context.l10n.commonContinue,
                onPressed: () {
                  context.read<SessionCubit>().acknowledgeAccountCreated();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
