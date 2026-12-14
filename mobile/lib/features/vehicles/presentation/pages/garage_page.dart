import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../service_logs/presentation/widgets/sync_status_banner.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';
import '../cubit/garage_cubit.dart';
import '../cubit/garage_state.dart';
import '../widgets/vehicle_artwork.dart';
import '../../../../l10n/l10n.dart';
import '../utils/vehicle_text.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/failure_messages.dart';

/// Section B Garage screen: B1 empty, B2 home, B3 timeline open, B4 multi-car.
class GaragePage extends StatelessWidget {
  const GaragePage({super.key});

  Future<void> _openAddVehicle(BuildContext context) async {
    final added = await context.push<bool>(AppRoutes.addVehicle);
    if (added == true && context.mounted) {
      await context.read<GarageCubit>().loadGarage();
    }
  }

  Future<void> _openVehicleDetail(BuildContext context, int vehicleId) async {
    final changed = await context.push<bool>('/vehicles/$vehicleId');
    if (changed == true && context.mounted) {
      await context.read<GarageCubit>().loadGarage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final firstName = context.select(
      (SessionCubit cubit) => cubit.state.firstName,
    );

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<GarageCubit, GarageState>(
          builder: (context, state) {
            if (state.status == GarageStatus.loading &&
                state.vehicles.isEmpty) {
              return const _GarageLoadingSkeleton();
            }

            return RefreshIndicator(
              color: c.accent,
              onRefresh: () => context.read<GarageCubit>().loadGarage(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  112,
                ),
                children: [
                  if (state.status == GarageStatus.error &&
                      state.error != null) ...[
                    Text(
                      _greeting(context, firstName, state.vehicles.length),
                      style: AppTypography.h1(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    AppBanner(
                      type: AppBannerType.error,
                      message: failureMessage(context.l10n, state.error!),
                      actionLabel: context.l10n.commonRetry,
                      onAction: () => context.read<GarageCubit>().loadGarage(),
                    ),
                  ] else if (state.vehicles.isEmpty) ...[
                    Text(
                      _greeting(context, firstName, 0),
                      style: AppTypography.h1(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    _EmptyGarageCard(onAddCar: () => _openAddVehicle(context)),
                  ] else if (state.vehicles.length == 1) ...[
                    Text(
                      _greeting(context, firstName, 1),
                      style: AppTypography.h1(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    SyncStatusBanner(
                      onOpenVehicle: (id) => _openVehicleDetail(context, id),
                    ),
                    _SingleCarGarageView(
                      vehicle: state.vehicles.first,
                      reminders:
                          state.remindersByVehicle[state.vehicles.first.id] ??
                          const [],
                      timelineExpanded: state.timelineExpanded,
                      onOpenDetail: () =>
                          _openVehicleDetail(context, state.vehicles.first.id),
                      onToggleTimeline: () {
                        HapticFeedback.selectionClick();
                        context.read<GarageCubit>().toggleTimeline();
                      },
                      onFindMechanic: () => context.go(AppRoutes.mechanics),
                      onAddAnother: () => _openAddVehicle(context),
                    ),
                  ] else ...[
                    Text(
                      context.l10n.garageYourGarage,
                      style: AppTypography.h1(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    SyncStatusBanner(
                      onOpenVehicle: (id) => _openVehicleDetail(context, id),
                    ),
                    for (final vehicle in state.vehicles) ...[
                      _MultiCarCard(
                        vehicle: vehicle,
                        reminders:
                            state.remindersByVehicle[vehicle.id] ?? const [],
                        onTap: () => _openVehicleDetail(context, vehicle.id),
                      ),
                      const SizedBox(height: AppSpacing.base),
                    ],
                    AppButton(
                      label: context.l10n.garageAddAnother,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _openAddVehicle(context),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _greeting(BuildContext context, String? firstName, int count) {
    final l10n = context.l10n;
    if (count > 1) return l10n.garageYourGarage;
    if (firstName != null && firstName.trim().isNotEmpty) {
      return l10n.garageHi(firstName.trim());
    }
    return l10n.garageYourGarage;
  }
}

class _GarageLoadingSkeleton extends StatelessWidget {
  const _GarageLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        112,
      ),
      children: const [
        AppSkeletonBlock(height: 28, width: 120),
        SizedBox(height: AppSpacing.base),
        AppSkeletonBlock(height: 196, radius: 20),
        SizedBox(height: AppSpacing.base),
        AppSkeletonBlock(height: 132, radius: AppRadii.banner),
      ],
    );
  }
}

/// B1 · Garage, empty card matching Figma `49:189`.
class _EmptyGarageCard extends StatelessWidget {
  const _EmptyGarageCard({required this.onAddCar});

  final VoidCallback onAddCar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: c.stage, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(Icons.photo_camera_outlined, size: 22, color: c.accent),
          ),
          const SizedBox(height: 14),
          Text(
            context.l10n.garageAddFirst,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.bodyFont,
              fontSize: 18,
              height: 24 / 18,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.garageAddFirstBody,
            textAlign: TextAlign.center,
            style: AppTypography.small(c.muted),
          ),
          const SizedBox(height: 18),
          AppButton(label: context.l10n.addACar, onPressed: onAddCar),
        ],
      ),
    );
  }
}

/// B2 & B3 · Single-car garage home with hero card, top focus card, and timeline.
class _SingleCarGarageView extends StatelessWidget {
  const _SingleCarGarageView({
    required this.vehicle,
    required this.reminders,
    required this.timelineExpanded,
    required this.onOpenDetail,
    required this.onToggleTimeline,
    required this.onFindMechanic,
    required this.onAddAnother,
  });

  final VehicleEntity vehicle;
  final List<VehicleReminderItemEntity> reminders;
  final bool timelineExpanded;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleTimeline;
  final VoidCallback onFindMechanic;
  final VoidCallback onAddAnother;

  @override
  Widget build(BuildContext context) {
    final sorted = _sortByUrgency(reminders);
    final lead = sorted.isNotEmpty ? sorted.first : null;
    final upcoming = sorted.length > 1
        ? sorted.sublist(1)
        : const <VehicleReminderItemEntity>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VehicleHeroCard(
          vehicle: vehicle,
          subtitle: vehicleHomeSubtitle(context.l10n, vehicle),
          onTap: onOpenDetail,
        ),
        const SizedBox(height: AppSpacing.base),
        _FocusStatusCard(
          vehicle: vehicle,
          leadReminder: lead,
          onFindMechanic: onFindMechanic,
          onOpenDetail: onOpenDetail,
        ),
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.base),
          _WhatsNextCard(
            items: upcoming,
            expanded: timelineExpanded,
            onToggle: onToggleTimeline,
            onOpenDetail: onOpenDetail,
          ),
        ],
        const SizedBox(height: AppSpacing.base),
        AppButton(
          label: context.l10n.garageAddAnother,
          variant: AppButtonVariant.secondary,
          onPressed: onAddAnother,
        ),
      ],
    );
  }
}

class _FocusStatusCard extends StatelessWidget {
  const _FocusStatusCard({
    required this.vehicle,
    required this.leadReminder,
    required this.onFindMechanic,
    required this.onOpenDetail,
  });

  final VehicleEntity vehicle;
  final VehicleReminderItemEntity? leadReminder;
  final VoidCallback onFindMechanic;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (!vehicle.isRemindersSupported) {
      return _CardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusSymbolCircle(
                  backgroundColor: c.unknownTint,
                  foregroundColor: c.unknown,
                  symbol: '?',
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.statusScheduleUnknown,
                        style: AppTypography.label(c.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.garageNoScheduleYet,
                        style: AppTypography.small(c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.base),
            AppButton(
              label: context.l10n.findAMechanic,
              onPressed: onFindMechanic,
            ),
          ],
        ),
      );
    }

    if (leadReminder == null) {
      return _CardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusSymbolCircle(
                  backgroundColor: c.okTint,
                  foregroundColor: c.ok,
                  icon: Icons.check_rounded,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.vehicleRemindersSupported,
                        style: AppTypography.label(c.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.garageOpenCar,
                        style: AppTypography.small(c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.base),
            AppButton(
              label: context.l10n.garageViewDetails,
              onPressed: onOpenDetail,
            ),
          ],
        ),
      );
    }

    final item = leadReminder!;
    final style = _statusVisual(c, item.status);

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusSymbolCircle(
                backgroundColor: style.bg,
                foregroundColor: style.fg,
                symbol: style.symbol,
                icon: style.icon,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      serviceKeyLabel(
                        context.l10n,
                        item.serviceKey,
                        item.label,
                      ),
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      vehicleReminderStateLabel(
                        context.l10n,
                        item.status,
                        item.stateLabel,
                      ),
                      style: AppTypography.small(style.fg),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.base),
          AppButton(
            label: context.l10n.findAMechanic,
            onPressed: onFindMechanic,
          ),
        ],
      ),
    );
  }
}

/// Expandable "What's next · N" timeline card matching Figma B2 & B3.
class _WhatsNextCard extends StatelessWidget {
  const _WhatsNextCard({
    required this.items,
    required this.expanded,
    required this.onToggle,
    required this.onOpenDetail,
  });

  final List<VehicleReminderItemEntity> items;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final first = items.first;
    final preview = serviceKeyLabel(l10n, first.serviceKey, first.label);
    final moreText = items.length > 1 ? l10n.garageMore(items.length - 1) : '';

    return _CardShell(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppRadii.banner),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.base),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.garageWhatsNext(items.length),
                          style: AppTypography.label(c.ink),
                        ),
                        if (!expanded) ...[
                          const SizedBox(height: 2),
                          Text(
                            '$preview$moreText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.small(c.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: c.accent,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.base,
                0,
                AppSpacing.base,
                AppSpacing.base,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++)
                    _TimelineRow(
                      item: items[i],
                      isLast: i == items.length - 1,
                      onTap: onOpenDetail,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.item,
    required this.isLast,
    required this.onTap,
  });

  final VehicleReminderItemEntity item;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = _statusVisual(c, item.status);
    final bucket = switch (item.status) {
      VehicleReminderStatus.overdue => context.l10n.garageBucketNow,
      VehicleReminderStatus.approaching => context.l10n.garageBucketSoon,
      VehicleReminderStatus.ok => context.l10n.garageBucketLater,
      VehicleReminderStatus.unknown => context.l10n.garageBucketUnknown,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  StatusSymbolCircle(
                    size: 32,
                    backgroundColor: style.bg,
                    foregroundColor: style.fg,
                    symbol: style.symbol,
                    icon: style.icon,
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: c.line,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bucket,
                      style: AppTypography.captionBold(
                        style.fg,
                      ).copyWith(letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      serviceKeyLabel(
                        context.l10n,
                        item.serviceKey,
                        item.label,
                      ),
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      vehicleReminderStateLabel(
                        context.l10n,
                        item.status,
                        item.stateLabel,
                      ),
                      style: AppTypography.small(c.muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// B4 · Multi-car card matching Figma `49:214`.
class _MultiCarCard extends StatelessWidget {
  const _MultiCarCard({
    required this.vehicle,
    required this.reminders,
    required this.onTap,
  });

  final VehicleEntity vehicle;
  final List<VehicleReminderItemEntity> reminders;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final summary = _summaryFor(context.l10n, c, vehicle, reminders);

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: Image.asset(
                  vehicleIllustrationAsset(vehicle),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => ColoredBox(color: c.card),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.base),
                child: Row(
                  children: [
                    StatusSymbolCircle(
                      backgroundColor: summary.bg,
                      foregroundColor: summary.fg,
                      symbol: summary.symbol,
                      icon: summary.icon,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicle.displayTitle,
                            style: AppTypography.label(c.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${vehicleOdometerLabel(context.l10n, vehicle)} · ${summary.statusText}',
                            style: AppTypography.small(summary.textColor),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.base),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

({Color bg, Color fg, String? symbol, IconData? icon}) _statusVisual(
  AutoCareColors c,
  VehicleReminderStatus status,
) {
  switch (status) {
    case VehicleReminderStatus.overdue:
      return (bg: c.overdueTint, fg: c.overdue, symbol: '!!', icon: null);
    case VehicleReminderStatus.approaching:
      return (bg: c.warnTint, fg: c.warn, symbol: '!', icon: null);
    case VehicleReminderStatus.ok:
      return (bg: c.okTint, fg: c.ok, symbol: null, icon: Icons.check_rounded);
    case VehicleReminderStatus.unknown:
      return (bg: c.unknownTint, fg: c.unknown, symbol: '?', icon: null);
  }
}

({
  Color bg,
  Color fg,
  Color textColor,
  String? symbol,
  IconData? icon,
  String statusText,
})
_summaryFor(
  AppLocalizations l10n,
  AutoCareColors c,
  VehicleEntity vehicle,
  List<VehicleReminderItemEntity> reminders,
) {
  if (!vehicle.isRemindersSupported) {
    return (
      bg: c.unknownTint,
      fg: c.unknown,
      textColor: c.muted,
      symbol: '?',
      icon: null,
      statusText: l10n.statusScheduleUnknown,
    );
  }
  final overdueCount = reminders
      .where((r) => r.status == VehicleReminderStatus.overdue)
      .length;
  if (overdueCount > 0) {
    return (
      bg: c.overdueTint,
      fg: c.overdue,
      textColor: c.overdue,
      symbol: '!!',
      icon: null,
      statusText: l10n.garageOverdueCount(overdueCount),
    );
  }
  final approachingCount = reminders
      .where((r) => r.status == VehicleReminderStatus.approaching)
      .length;
  if (approachingCount > 0) {
    return (
      bg: c.warnTint,
      fg: c.warn,
      textColor: c.warn,
      symbol: '!',
      icon: null,
      statusText: l10n.garageApproachingCount(approachingCount),
    );
  }
  return (
    bg: c.okTint,
    fg: c.ok,
    textColor: c.ok,
    symbol: null,
    icon: Icons.check_rounded,
    statusText: l10n.reminderStateOk,
  );
}

List<VehicleReminderItemEntity> _sortByUrgency(
  List<VehicleReminderItemEntity> items,
) {
  int rank(VehicleReminderStatus s) => switch (s) {
    VehicleReminderStatus.overdue => 0,
    VehicleReminderStatus.approaching => 1,
    VehicleReminderStatus.unknown => 2,
    VehicleReminderStatus.ok => 3,
  };
  final copy = [...items];
  copy.sort((a, b) => rank(a.status).compareTo(rank(b.status)));
  return copy;
}
