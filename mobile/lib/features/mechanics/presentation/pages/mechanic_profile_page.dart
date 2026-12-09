import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/availability.dart';
import '../../domain/entities/mechanic_profile.dart';
import '../../domain/mechanic_display.dart';
import '../cubit/mechanic_profile_cubit.dart';
import '../cubit/mechanic_profile_state.dart';
import '../widgets/contact_sheet.dart';
import '../widgets/not_checked_section.dart' show verificationTag;

/// F7 · Mechanic profile, F8 · Contact (sheet), F9 · Not available,
/// F10 · Availability unknown (US-11).
class MechanicProfilePage extends StatelessWidget {
  const MechanicProfilePage({super.key, this.onBack, this.now});

  /// Back to results (also F9's "Back to results").
  final VoidCallback? onBack;

  /// For tests; defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final back = onBack ?? () => Navigator.of(context).maybePop();
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<MechanicProfileCubit, MechanicProfileState>(
          builder: (context, state) => ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              _Header(onBack: back),
              const SizedBox(height: 14),
              ...switch (state) {
                MechanicProfileLoading() => const [
                  SizedBox(height: AppSpacing.xxl),
                  AppLoadingIndicator(message: 'Loading mechanic…'),
                ],
                MechanicProfileError(:final message) => [
                  AppErrorBanner(
                    message: message,
                    onRetry: context.read<MechanicProfileCubit>().load,
                  ),
                ],
                MechanicProfileNotAvailable() => [
                  const _NotAvailableCard(),
                  const SizedBox(height: 14),
                  AppButton(label: 'Back to results', onPressed: back),
                ],
                MechanicProfileLoaded(:final profile) => _profile(
                  context,
                  profile,
                ),
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _profile(BuildContext context, MechanicProfile profile) {
    final c = context.colors;
    return [
      _SummaryCard(
        profile: profile,
        now: now ?? DateTime.now(),
        onContact: () => showContactSheet(
          context,
          name: profile.name,
          isDemo: profile.usesDemoContact,
        ),
      ),
      const SizedBox(height: 14),
      const _Overline('CHECKED BY NKENTEN'),
      const SizedBox(height: 14),
      _Card(
        child: profile.assessedServices.isEmpty
            ? Text(
                "Nkenten hasn't checked this mechanic's skills yet.",
                style: AppTypography.small(c.muted),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final s in profile.assessedServices) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.check,
                          size: 16,
                          color: c.ok,
                          semanticLabel: 'Checked',
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.label,
                            style: AppTypography.small(c.ink),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (profile.assessedOn != null)
                    Text(
                      assessedByLine(profile.assessedOn!),
                      style: AppTypography.caption(c.muted),
                    ),
                ],
              ),
      ),
      if (profile.otherServices.isNotEmpty) ...[
        const SizedBox(height: 14),
        _SelfReportedSection(services: profile.otherServices),
      ],
    ];
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.profile,
    required this.now,
    required this.onContact,
  });

  final MechanicProfile profile;
  final DateTime now;
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dotColour = switch (profile.availability.status) {
      AvailabilityStatus.available => c.ok,
      AvailabilityStatus.busy => c.warn,
      AvailabilityStatus.unavailable => c.overdue,
      AvailabilityStatus.unknown => c.unknown,
    };
    return _Card(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.stage,
                  borderRadius: BorderRadius.circular(AppRadii.field),
                  border: Border.all(color: c.line),
                ),
                child: ExcludeSemantics(
                  child: Text(
                    initials(profile.name),
                    style: AppTypography.label(c.ink),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          displayName(profile.name),
                          style: AppTypography.h2(c.ink),
                        ),
                        if (profile.isDemo) const AppTag(kind: AppTagKind.demo),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      serviceAreaLine(
                        profile.neighbourhood,
                        profile.serviceRadiusKm,
                      ),
                      style: AppTypography.caption(c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColour,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  profileAvailabilityLine(profile.availability, now),
                  style: AppTypography.caption(c.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppButton(label: 'Contact this garage', onPressed: onContact),
        ],
      ),
    );
  }
}

/// "1 more skill, not checked", collapsed. Dashed tag when open (NFR-04:
/// self-reported never looks like assessed).
class _SelfReportedSection extends StatefulWidget {
  const _SelfReportedSection({required this.services});

  final List<ProfileService> services;

  @override
  State<_SelfReportedSection> createState() => _SelfReportedSectionState();
}

class _SelfReportedSectionState extends State<_SelfReportedSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadii.banner),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.banner),
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          moreSkillsLabel(widget.services.length),
                          style: AppTypography.label(c.ink),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Not checked by Nkenten yet',
                          style: AppTypography.caption(c.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: c.ink,
                    semanticLabel: _expanded ? 'Hide' : 'Show',
                  ),
                ],
              ),
              if (_expanded) ...[
                for (final s in widget.services) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(s.label, style: AppTypography.small(c.ink)),
                  const SizedBox(height: AppSpacing.xs),
                  AppTag(kind: verificationTag(s.verification)),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotAvailableCard extends StatelessWidget {
  const _NotAvailableCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Card(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: c.stage, shape: BoxShape.circle),
            child: Icon(Icons.info_outline, size: 20, color: c.ink),
          ),
          const SizedBox(height: 10),
          Text(
            "This listing isn't available",
            textAlign: TextAlign.center,
            style: AppTypography.h2(c.ink),
          ),
          const SizedBox(height: 10),
          Text(
            'It may be under review. Pick another mechanic.',
            textAlign: TextAlign.center,
            style: AppTypography.small(c.muted),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Material(
          color: c.surface,
          shape: const CircleBorder(),
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: Icon(Icons.chevron_left, color: c.ink),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text('Mechanic', style: AppTypography.label(c.ink)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AppRadii.banner),
      boxShadow: AppShadows.card,
    ),
    child: child,
  );
}

class _Overline extends StatelessWidget {
  const _Overline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.captionBold(
      context.colors.muted,
    ).copyWith(letterSpacing: 1.92),
  );
}
