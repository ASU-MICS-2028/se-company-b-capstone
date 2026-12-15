import 'package:flutter/material.dart';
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
                  ] else ...[
                    // One list for one car or many (B2/B4): a row per car,
                    // and the car's page holds its photo and full details.
                    Text(
                      _greeting(context, firstName, state.vehicles.length),
                      style: AppTypography.h1(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    SyncStatusBanner(
                      onOpenVehicle: (id) => _openVehicleDetail(context, id),
                    ),
                    for (final vehicle in state.vehicles) ...[
                      _CarRow(
                        vehicle: vehicle,
                        reminders:
                            state.remindersByVehicle[vehicle.id] ?? const [],
                        onTap: () => _openVehicleDetail(context, vehicle.id),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const SizedBox(height: AppSpacing.xs),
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
/// One car in the Garage list. Tapping it opens the car's page (B5).
class _CarRow extends StatelessWidget {
  const _CarRow({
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
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: SizedBox(
                    width: 72,
                    height: 56,
                    child: Image.asset(
                      vehicleIllustrationAsset(vehicle),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => ColoredBox(color: c.card),
                    ),
                  ),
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
                        vehicleOdometerLabel(context.l10n, vehicle),
                        style: AppTypography.small(c.muted),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          StatusSymbolCircle(
                            backgroundColor: summary.bg,
                            foregroundColor: summary.fg,
                            symbol: summary.symbol,
                            icon: summary.icon,
                            size: 22,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              summary.statusText,
                              style: AppTypography.small(summary.textColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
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
