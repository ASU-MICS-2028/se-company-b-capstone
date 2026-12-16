import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../reminders/presentation/pages/reminders_page.dart';
import '../../../service_logs/presentation/cubit/service_history_cubit.dart';
import '../../../service_logs/presentation/pages/log_service_page.dart';
import '../../../service_logs/presentation/widgets/service_history_section.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_enums.dart';
import '../../domain/entities/vehicle_inputs.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';
import '../cubit/vehicle_detail_cubit.dart';
import '../cubit/vehicle_detail_state.dart';
import '../widgets/vehicle_artwork.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/l10n.dart';
import '../utils/vehicle_text.dart';
import '../../../../l10n/failure_messages.dart';

/// B5 · Car details & B6 · Car details, no schedule (Figma `48:159`, `49:252`).
class VehicleDetailPage extends StatefulWidget {
  const VehicleDetailPage({super.key, required this.vehicleId});

  final int vehicleId;

  @override
  State<VehicleDetailPage> createState() => _VehicleDetailPageState();
}

class _VehicleDetailPageState extends State<VehicleDetailPage> {
  bool _hasChanges = false;
  int? _loadedRemindersForVehicleId;

  RemindersCubit? _maybeRemindersCubit(BuildContext context) {
    try {
      return context.read<RemindersCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _syncRemindersIfPresent(BuildContext context, VehicleEntity vehicle) {
    final cubit = _maybeRemindersCubit(context);
    if (cubit == null) return;
    if (_loadedRemindersForVehicleId == vehicle.id) return;
    _loadedRemindersForVehicleId = vehicle.id;
    cubit.loadReminders(
      vehicle.id,
      isMinderVehicle: vehicle.make.toLowerCase() == 'honda',
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop(_hasChanges);
    } else {
      context.go(AppRoutes.garage);
    }
  }

  Future<void> _openEditSheet(VehicleEntity vehicle) async {
    final cubit = context.read<VehicleDetailCubit>();
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider<VehicleDetailCubit>.value(
        value: cubit,
        child: _EditVehicleSheet(vehicle: vehicle),
      ),
    );
    if (updated == true) {
      _hasChanges = true;
      if (mounted) {
        final remCubit = _maybeRemindersCubit(context);
        if (remCubit != null) {
          await remCubit.loadReminders(
            widget.vehicleId,
            isMinderVehicle: vehicle.make.toLowerCase() == 'honda',
          );
        }
      }
    }
  }

  Future<void> _openLogService(VehicleEntity vehicle) async {
    final result = await context.push<LogServiceResult>(
      AppRoutes.logServicePath(vehicle.id),
      extra: LogServiceRouteArgs(
        vehicleTitle: vehicle.displayTitle,
        latestOdometerKm: vehicle.latestOdometerKm,
        latestOdometerDate: vehicle.latestOdometerAt,
      ),
    );
    if (result != null && mounted) {
      _hasChanges = true;
      final remCubit = _maybeRemindersCubit(context);
      await Future.wait([
        context.read<VehicleDetailCubit>().loadVehicle(widget.vehicleId),
        context.read<ServiceHistoryCubit>().loadHistory(widget.vehicleId),
        if (remCubit != null) remCubit.refresh(),
      ]);
      if (mounted) {
        showAppSnackbar(context, result.snackbarMessage);
      }
    }
  }

  Future<void> _confirmDelete(VehicleEntity vehicle) async {
    final c = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(
          context.l10n.vehicleRemoveTitle(vehicle.displayTitle),
          style: AppTypography.h2(c.ink),
        ),
        content: Text(
          context.l10n.vehicleRemoveBody,
          style: AppTypography.small(c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              context.l10n.commonCancel,
              style: AppTypography.label(c.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              context.l10n.commonRemove,
              style: AppTypography.label(c.overdue),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = await context.read<VehicleDetailCubit>().deleteVehicle();
      if (ok && mounted) {
        context.pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: BlocConsumer<VehicleDetailCubit, VehicleDetailState>(
          listener: (context, state) {
            if (state.vehicle != null) {
              _syncRemindersIfPresent(context, state.vehicle!);
            }
          },
          builder: (context, state) {
            final vehicle = state.vehicle;
            if (vehicle != null) {
              _syncRemindersIfPresent(context, vehicle);
            }

            if (state.status == VehicleDetailStatus.loading &&
                vehicle == null) {
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  _DetailTopBar(onBack: _goBack),
                  const SizedBox(height: AppSpacing.base),
                  const AppSkeletonBlock(height: 196, radius: 20),
                  const SizedBox(height: AppSpacing.base),
                  const AppSkeletonBlock(height: 48, radius: AppRadii.pill),
                  const SizedBox(height: AppSpacing.base),
                  const AppSkeletonBlock(height: 92, radius: AppRadii.banner),
                ],
              );
            }

            if (vehicle == null) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    _DetailTopBar(onBack: _goBack),
                    const SizedBox(height: AppSpacing.base),
                    AppBanner(
                      type: AppBannerType.error,
                      message: state.error == null
                          ? context.l10n.vehicleLoadError
                          : failureMessage(context.l10n, state.error!),
                      actionLabel: context.l10n.commonRetry,
                      onAction: () => context
                          .read<VehicleDetailCubit>()
                          .loadVehicle(widget.vehicleId),
                    ),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              children: [
                _DetailTopBar(
                  onBack: _goBack,
                  onEdit: () => _openEditSheet(vehicle),
                ),
                const SizedBox(height: AppSpacing.base),
                if (state.error != null) ...[
                  AppBanner(
                    type: AppBannerType.error,
                    message: failureMessage(context.l10n, state.error!),
                  ),
                  const SizedBox(height: AppSpacing.base),
                ],
                VehicleHeroCard(
                  vehicle: vehicle,
                  subtitle: vehicleDetailSubtitle(context.l10n, vehicle),
                  badgeIcon: vehicle.isRemindersSupported
                      ? Icons.check_rounded
                      : Icons.help_outline_rounded,
                  badgeIconColor: vehicle.isRemindersSupported ? c.ok : c.muted,
                  badgeLabel: vehicle.isRemindersSupported
                      ? context.l10n.vehicleScheduleSupported
                      : context.l10n.statusScheduleUnknown,
                ),
                const SizedBox(height: AppSpacing.base),
                _DetailSegmentedTabs(
                  activeTab: state.activeTab,
                  onSelected: (tab) {
                    HapticFeedback.selectionClick();
                    context.read<VehicleDetailCubit>().selectTab(tab);
                  },
                ),
                const SizedBox(height: AppSpacing.base),
                switch (state.activeTab) {
                  VehicleDetailTab.reminders =>
                    _maybeRemindersCubit(context) != null
                        ? RemindersSectionView(
                            vehicleId: vehicle.id,
                            vehicleTitle: vehicle.displayTitle,
                            isMinderVehicle:
                                vehicle.make.toLowerCase() == 'honda',
                            isManualVehicle: vehicle.isManual,
                            handbookConfirmed: vehicle.handbookConfirmed,
                            latestOdometerKm: vehicle.latestOdometerKm,
                            latestOdometerDate: vehicle.latestOdometerAt,
                            onConfirmManual: () => _openEditSheet(vehicle),
                            onFindMechanic: () =>
                                context.go(AppRoutes.mechanics),
                            onLogService: () => _openLogService(vehicle),
                            onDataChanged: () {
                              _hasChanges = true;
                              context.read<VehicleDetailCubit>().loadVehicle(
                                widget.vehicleId,
                              );
                            },
                          )
                        : _RemindersTabBody(
                            vehicle: vehicle,
                            reminders: state.reminders,
                            onEditCar: () => _openEditSheet(vehicle),
                            onFindMechanic: () =>
                                context.go(AppRoutes.mechanics),
                            onLogService: () => _openLogService(vehicle),
                          ),
                  VehicleDetailTab.overview => _OverviewTabBody(
                    vehicle: vehicle,
                    onEdit: () => _openEditSheet(vehicle),
                    onDelete: () => _confirmDelete(vehicle),
                  ),
                  VehicleDetailTab.history => ServiceHistorySection(
                    onLogService: () => _openLogService(vehicle),
                    onRetry: () => context
                        .read<ServiceHistoryCubit>()
                        .loadHistory(widget.vehicleId),
                    onConflictResolved: () {
                      _hasChanges = true;
                      context.read<VehicleDetailCubit>().loadVehicle(
                        widget.vehicleId,
                      );
                    },
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.onBack, this.onEdit});

  final VoidCallback onBack;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        _CircleIconButton(
          icon: Icons.chevron_left_rounded,
          size: 24,
          label: context.l10n.commonBack,
          onTap: onBack,
        ),
        Expanded(
          child: Text(
            context.l10n.vehicleCarDetails,
            textAlign: TextAlign.center,
            style: AppTypography.label(c.ink).copyWith(fontSize: 16),
          ),
        ),
        if (onEdit != null)
          _CircleIconButton(
            icon: Icons.edit_outlined,
            size: 20,
            label: context.l10n.vehicleEditDetails,
            onTap: onEdit!,
          )
        else
          const SizedBox(width: 44),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.size,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.surface,
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: CircleBorder(),
            child: Icon(icon, size: size, color: c.ink),
          ),
        ),
      ),
    );
  }
}

class _DetailSegmentedTabs extends StatelessWidget {
  const _DetailSegmentedTabs({
    required this.activeTab,
    required this.onSelected,
  });

  final VehicleDetailTab activeTab;
  final ValueChanged<VehicleDetailTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tabs = [
      (tab: VehicleDetailTab.overview, label: context.l10n.vehicleTabOverview),
      (
        tab: VehicleDetailTab.reminders,
        label: context.l10n.vehicleTabReminders,
      ),
      (tab: VehicleDetailTab.history, label: context.l10n.vehicleTabHistory),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          for (final entry in tabs)
            Expanded(
              // Tells a screen reader these are tabs and which one is open.
              child: Semantics(
                button: true,
                selected: activeTab == entry.tab,
                child: GestureDetector(
                  onTap: () => onSelected(entry.tab),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    // 12 + 20 + 12 = a 44 dp tap target (NFR-04).
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: activeTab == entry.tab
                          ? c.accent
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      entry.label,
                      style: AppTypography.label(
                        activeTab == entry.tab ? c.onAccent : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RemindersTabBody extends StatelessWidget {
  const _RemindersTabBody({
    required this.vehicle,
    required this.reminders,
    required this.onEditCar,
    required this.onFindMechanic,
    required this.onLogService,
  });

  final VehicleEntity vehicle;
  final List<VehicleReminderItemEntity> reminders;
  final VoidCallback onEditCar;
  final VoidCallback onFindMechanic;
  final VoidCallback onLogService;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (!vehicle.isRemindersSupported) {
      final needsManualConfirm =
          !vehicle.isManual && !vehicle.handbookConfirmed;
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.base),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.banner),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                            needsManualConfirm
                                ? context.l10n.vehicleRemindersLimited
                                : context.l10n.statusScheduleUnknown,
                            style: AppTypography.label(c.ink),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            needsManualConfirm
                                ? context.l10n.vehicleConfirmManualForCar
                                : context.l10n.vehicleNoVerifiedSchedule,
                            style: AppTypography.small(c.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.base),
                if (needsManualConfirm)
                  AppButton(
                    label: context.l10n.vehicleConfirmManualButton,
                    variant: AppButtonVariant.secondary,
                    onPressed: onEditCar,
                  )
                else
                  AppButton(
                    label: context.l10n.findAMechanic,
                    variant: AppButtonVariant.secondary,
                    onPressed: onFindMechanic,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          AppButton(label: context.l10n.logAService, onPressed: onLogService),
        ],
      );
    }

    if (reminders.isEmpty) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.base),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.banner),
              boxShadow: AppShadows.card,
            ),
            child: Text(
              context.l10n.vehicleNoServicesYet,
              style: AppTypography.small(c.muted),
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          AppButton(label: context.l10n.logAService, onPressed: onLogService),
        ],
      );
    }

    return Column(
      children: [
        for (final item in reminders) ...[
          _ReminderProgressCard(
            item: item,
            onTap: () => _showExplanation(context, item),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: AppSpacing.xs),
        AppButton(label: context.l10n.logAService, onPressed: onLogService),
      ],
    );
  }

  void _showExplanation(BuildContext context, VehicleReminderItemEntity item) {
    final c = context.colors;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(
          serviceKeyLabel(context.l10n, item.serviceKey, item.label),
          style: AppTypography.h2(c.ink),
        ),
        content: Text(
          item.explanation.isNotEmpty
              ? item.explanation
              : vehicleReminderStateLabel(
                  context.l10n,
                  item.status,
                  vehicleReminderStateLabel(
                    context.l10n,
                    item.status,
                    item.stateLabel,
                  ),
                ),
          style: AppTypography.small(c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              context.l10n.commonClose,
              style: AppTypography.label(c.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderProgressCard extends StatelessWidget {
  const _ReminderProgressCard({required this.item, required this.onTap});

  final VehicleReminderItemEntity item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fraction = item.progressFraction;

    final Color ringColor;
    final String centerText;
    final Color subtitleColor;

    switch (item.status) {
      case VehicleReminderStatus.overdue:
        ringColor = c.overdue;
        centerText = '!!';
        subtitleColor = c.overdue;
      case VehicleReminderStatus.approaching:
        ringColor = c.accent;
        centerText = fraction != null
            ? context.l10n.commonPercent((fraction * 100).round())
            : '!';
        subtitleColor = c.warn;
      case VehicleReminderStatus.ok:
        ringColor = c.ok;
        centerText = fraction != null
            ? context.l10n.commonPercent((fraction * 100).round())
            : '✓';
        subtitleColor = c.ok;
      case VehicleReminderStatus.unknown:
        ringColor = c.line;
        centerText = '?';
        subtitleColor = c.muted;
    }

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.banner),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.base),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: item.status == VehicleReminderStatus.overdue
                              ? 1.0
                              : (fraction ?? 0.0),
                          strokeWidth: 4.5,
                          backgroundColor: c.line,
                          color: ringColor,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Text(centerText, style: AppTypography.captionBold(c.ink)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.base),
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
                        style: AppTypography.small(subtitleColor),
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

class _OverviewTabBody extends StatelessWidget {
  const _OverviewTabBody({
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
  });

  final VehicleEntity vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = <(String, String)>[
      (context.l10n.vehicleMakeAndModel, '${vehicle.make} ${vehicle.model}'),
      (context.l10n.vehicleModelYear, '${vehicle.modelYear}'),
      (
        context.l10n.vehicleEngine,
        powertrainLabel(context.l10n, vehicle.powertrain),
      ),
      (
        context.l10n.vehicleBodyStyle,
        bodyStyleLabel(context.l10n, vehicle.bodyStyle),
      ),
      (
        context.l10n.vehicleFirstSoldIn,
        sourceMarketLabel(context.l10n, vehicle.sourceMarket),
      ),
      (
        context.l10n.vehicleDrivingConditions,
        drivingConditionLabel(context.l10n, vehicle.drivingCondition),
      ),
      (
        context.l10n.vehicleOdometer,
        vehicleOdometerLabel(context.l10n, vehicle),
      ),
      (
        context.l10n.vehicleScheduleSource,
        vehicle.isManual
            ? context.l10n.vehicleManualEntry
            : context.l10n.vehicleCatalogue('${vehicle.catalogueId}'),
      ),
      (
        context.l10n.vehicleManualConfirmed,
        vehicle.handbookConfirmed
            ? context.l10n.commonYes
            : context.l10n.commonNotYet,
      ),
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.base),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.banner),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(rows[i].$1, style: AppTypography.small(c.muted)),
                      const SizedBox(width: AppSpacing.md),
                      Flexible(
                        child: Text(
                          rows[i].$2,
                          textAlign: TextAlign.end,
                          style: AppTypography.label(c.ink),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < rows.length - 1)
                  Divider(height: 1, thickness: 1, color: c.line),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        AppButton(
          label: context.l10n.vehicleEditDetails,
          variant: AppButtonVariant.secondary,
          onPressed: onEdit,
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton(
            onPressed: onDelete,
            child: Text(
              context.l10n.vehicleRemoveCar,
              style: AppTypography.label(c.overdue),
            ),
          ),
        ),
      ],
    );
  }
}

class _EditVehicleSheet extends StatefulWidget {
  const _EditVehicleSheet({required this.vehicle});

  final VehicleEntity vehicle;

  @override
  State<_EditVehicleSheet> createState() => _EditVehicleSheetState();
}

class _EditVehicleSheetState extends State<_EditVehicleSheet> {
  late final TextEditingController _nicknameController;
  late SourceMarket _sourceMarket;
  late BodyStyle _bodyStyle;
  late DrivingCondition _drivingCondition;
  late bool _handbookConfirmed;
  int _shakeTrigger = 0;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(
      text: widget.vehicle.nickname ?? '',
    );
    _sourceMarket = widget.vehicle.sourceMarket;
    _bodyStyle = widget.vehicle.bodyStyle;
    _drivingCondition = widget.vehicle.drivingCondition;
    _handbookConfirmed = widget.vehicle.handbookConfirmed;
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await context.read<VehicleDetailCubit>().updateVehicle(
      UpdateVehicleInput(
        nickname: _nicknameController.text.trim(),
        sourceMarket: _sourceMarket,
        bodyStyle: _bodyStyle,
        drivingCondition: _drivingCondition,
        handbookConfirmed: _handbookConfirmed,
      ),
    );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    } else if (mounted) {
      setState(() => _shakeTrigger++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: c.stage,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.lg + bottomInset,
      ),
      child: BlocBuilder<VehicleDetailCubit, VehicleDetailState>(
        builder: (context, state) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.line,
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  context.l10n.vehicleEditDetails,
                  style: AppTypography.h1(c.ink),
                ),
                const SizedBox(height: AppSpacing.base),
                AppTextField(
                  label: context.l10n.vehicleNickname,
                  controller: _nicknameController,
                  hintText: context.l10n.vehicleNicknameHint,
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  context.l10n.vehicleFirstSoldIn,
                  style: AppTypography.label(c.ink),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<SourceMarket>(
                  initialValue: _sourceMarket,
                  items: [
                    for (final m in SourceMarket.values)
                      DropdownMenuItem(
                        value: m,
                        child: Text(sourceMarketLabel(context.l10n, m)),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _sourceMarket = v);
                  },
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  context.l10n.vehicleBodyStyle,
                  style: AppTypography.label(c.ink),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<BodyStyle>(
                  initialValue: _bodyStyle,
                  items: [
                    for (final b in BodyStyle.values)
                      DropdownMenuItem(
                        value: b,
                        child: Text(bodyStyleLabel(context.l10n, b)),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _bodyStyle = v);
                  },
                ),
                const SizedBox(height: AppSpacing.base),
                Text(
                  context.l10n.vehicleDrivingConditions,
                  style: AppTypography.label(c.ink),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<DrivingCondition>(
                  initialValue: _drivingCondition,
                  items: [
                    for (final d in DrivingCondition.values)
                      DropdownMenuItem(
                        value: d,
                        child: Text(drivingConditionLabel(context.l10n, d)),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _drivingCondition = v);
                  },
                ),
                const SizedBox(height: AppSpacing.base),
                AppCheckbox(
                  key: const Key('edit_handbook_confirmed_checkbox'),
                  checked: _handbookConfirmed,
                  label: context.l10n.vehicleManualCheckbox,
                  onChanged: (v) => setState(() => _handbookConfirmed = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: context.l10n.vehicleSaveChanges,
                  isLoading: state.isSaving,
                  shakeTrigger: _shakeTrigger,
                  onPressed: _save,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
