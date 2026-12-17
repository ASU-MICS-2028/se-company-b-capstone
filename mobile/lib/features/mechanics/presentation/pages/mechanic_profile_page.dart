import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/availability.dart';
import '../../domain/entities/mechanic_profile.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/mechanic_display.dart';
import '../utils/mechanic_text.dart';
import '../cubit/mechanic_profile_cubit.dart';
import '../cubit/mechanic_profile_state.dart';
import '../widgets/contact_sheet.dart';
import '../widgets/request_service_sheet.dart';
import '../widgets/service_picker_field.dart' show showServicePicker;
import '../widgets/not_checked_section.dart' show verificationTag;
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

/// F7 · Mechanic profile, F8 · Call (sheet), F9 · Not available,
/// F10 · Availability unknown (US-11), F11 · Confirm request (#216).
class MechanicProfilePage extends StatelessWidget {
  const MechanicProfilePage({
    super.key,
    this.onBack,
    this.now,
    this.serviceId,
    this.serviceLabel,
    this.neighbourhood,
    this.onRequestSent,
  });

  /// Back to results (also F9's context.l10n.mechBackToResults).
  final VoidCallback? onBack;

  /// The service the driver searched for (F3). Null when the profile was
  /// opened without a search, e.g. from a saved link: then the driver picks
  /// one of this garage's services first.
  final String? serviceId;
  final String? serviceLabel;

  /// The search area, if the driver searched by neighbourhood.
  final String? neighbourhood;

  /// F12: called with the garage's id, name and whether it uses the demo
  /// sheet.
  final void Function(String id, String name, bool isDemo)? onRequestSent;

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
                MechanicProfileLoading() => [
                  SizedBox(height: AppSpacing.xxl),
                  AppLoadingIndicator(message: context.l10n.mechLoading),
                ],
                MechanicProfileError(:final failure) => [
                  AppErrorBanner(
                    message: failureMessage(context.l10n, failure),
                    onRetry: context.read<MechanicProfileCubit>().load,
                  ),
                ],
                MechanicProfileNotAvailable() => [
                  const _NotAvailableCard(),
                  const SizedBox(height: 14),
                  AppButton(
                    label: context.l10n.mechBackToResults,
                    onPressed: back,
                  ),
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
        onRequest:
            profile.assessedServices.isEmpty && profile.otherServices.isEmpty
            ? null
            : () => _request(context, profile),
        onCall: () => showContactSheet(
          context,
          name: profile.name,
          isDemo: profile.usesDemoContact,
        ),
      ),
      const SizedBox(height: 14),
      _Overline(context.l10n.mechCheckedByNkentenHeading),
      const SizedBox(height: 14),
      _Card(
        child: profile.assessedServices.isEmpty
            ? Text(
                context.l10n.mechSkillsNotCheckedYet,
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
                          semanticLabel: context.l10n.mechChecked,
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
                      assessedByLine(context.l10n, profile.assessedOn!),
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

  Future<void> _request(BuildContext context, MechanicProfile profile) async {
    var id = serviceId;
    var label = serviceLabel ?? '';
    if (id == null) {
      final offered = [...profile.assessedServices, ...profile.otherServices];
      id = offered.length == 1
          ? offered.single.category
          : await showServicePicker(context, [
              for (final s in offered)
                ServiceCategory(
                  id: s.category,
                  label: s.label,
                  searchable: true,
                ),
            ], null);
      if (id == null) return;
      label = offered.firstWhere((s) => s.category == id).label;
    }
    if (!context.mounted) return;
    final sent = await showRequestServiceSheet(
      context,
      request: ServiceRequest(
        mechanicId: profile.id,
        serviceId: id,
        neighbourhood: neighbourhood,
      ),
      serviceLabel: label,
      name: profile.name,
    );
    if (sent && context.mounted) {
      onRequestSent?.call(profile.id, profile.name, profile.usesDemoContact);
    }
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.profile,
    required this.now,
    required this.onRequest,
    required this.onCall,
  });

  final MechanicProfile profile;
  final DateTime now;

  /// F11. Null (disabled) when the listing has no services to ask for.
  final VoidCallback? onRequest;

  /// F8.
  final VoidCallback onCall;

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
                        context.l10n,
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
                  profileAvailabilityLine(
                    context.l10n,
                    profile.availability,
                    now,
                  ),
                  style: AppTypography.caption(c.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppButton(
            label: context.l10n.mechRequestService,
            onPressed: onRequest,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: context.l10n.mechCallGarage,
            variant: AppButtonVariant.secondary,
            onPressed: onCall,
          ),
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
                          moreSkillsLabel(context.l10n, widget.services.length),
                          style: AppTypography.label(c.ink),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          context.l10n.mechNotCheckedYet,
                          style: AppTypography.caption(c.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: c.ink,
                    semanticLabel: _expanded
                        ? context.l10n.commonHide
                        : context.l10n.commonShow,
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
          const AppIllustrationView(AppIllustration.profileUnavailable),
          const SizedBox(height: 10),
          Text(
            context.l10n.mechListingUnavailable,
            textAlign: TextAlign.center,
            style: AppTypography.h2(c.ink),
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n.mechUnderReview,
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
            tooltip: context.l10n.commonBack,
            icon: Icon(Icons.chevron_left, color: c.ink),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(context.l10n.mechMechanic, style: AppTypography.label(c.ink)),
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
