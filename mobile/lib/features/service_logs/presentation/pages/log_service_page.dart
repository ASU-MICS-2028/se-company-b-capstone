import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/comfort/comfort_cubit.dart';
import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/service_key.dart';
import '../../domain/entities/service_log_entity.dart';
import '../../domain/entities/service_log_inputs.dart';
import '../../domain/validators/service_log_validator.dart';
import '../bloc/log_service_bloc.dart';
import '../bloc/log_service_event.dart';
import '../bloc/log_service_state.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/l10n.dart';
import '../../../../l10n/failure_messages.dart';

/// Result returned when [LogServicePage] finishes and pops back to the caller.
class LogServiceResult {
  const LogServiceResult({
    required this.savedOffline,
    required this.snackbarMessage,
    required this.logs,
  });

  final bool savedOffline;
  final String snackbarMessage;
  final List<ServiceLogEntity> logs;
}

/// Optional route arguments passed when opening [LogServicePage].
class LogServiceRouteArgs {
  const LogServiceRouteArgs({
    required this.vehicleTitle,
    this.latestOdometerKm,
    this.latestOdometerDate,
  });

  final String vehicleTitle;
  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;
}

/// Section D Log a service 4-step wizard + D6 Service logged completion
/// (Figma `48:212`, `51:274`, `51:296`, `51:318`, `51:342`, `51:373`, `101:703`, `170:761`).
class LogServicePage extends StatefulWidget {
  const LogServicePage({super.key});

  @override
  State<LogServicePage> createState() => _LogServicePageState();
}

class _LogServicePageState extends State<LogServicePage> {
  final TextEditingController _odometerController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final FocusNode _odometerFocusNode = FocusNode();
  bool _showMoreServices = false;
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _odometerController.dispose();
    _notesController.dispose();
    _odometerFocusNode.dispose();
    super.dispose();
  }

  void _handleBack(LogServiceState state) {
    HapticFeedback.selectionClick();
    if (state.step > 1 && !state.isSaved) {
      context.read<LogServiceBloc>().add(const LogServiceStepBack());
      return;
    }
    if (context.canPop()) {
      context.pop();
    }
  }

  Future<void> _pickDate(LogServiceState state) async {
    final now = DateTime.now();
    final initial = state.serviceDate ?? DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: context.l10n.logDateOfService,
    );
    if (picked != null && mounted) {
      HapticFeedback.selectionClick();
      context.read<LogServiceBloc>().add(LogServiceDateChanged(picked));
    }
  }

  String _onlineSnackbarText(LogServiceState state) {
    final l10n = context.l10n;
    if (state.includesOilService) {
      return l10n.logSavedOil;
    }
    if (state.selectedServices.length == 1) {
      return l10n.logSavedOne(
        serviceHistoryLabel(l10n, state.selectedServices.first),
      );
    }
    return l10n.logSaved;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<LogServiceBloc, LogServiceState>(
      listenWhen: (prev, next) =>
          prev.status != next.status ||
          prev.odometerText != next.odometerText ||
          (next.error != null && next.error != prev.error) ||
          (next.dateInFuture && !prev.dateInFuture) ||
          (next.odometerError != null &&
              next.odometerError != prev.odometerError) ||
          (next.needsConfirmation && !prev.needsConfirmation),
      listener: (context, state) {
        if (state.error != null ||
            state.dateInFuture ||
            state.odometerError != null ||
            state.needsConfirmation) {
          setState(() => _shakeTrigger++);
        }
        if (_odometerController.text != state.odometerText) {
          _odometerController.text = state.odometerText;
        }
        if (state.status == LogServiceStatus.savedOffline && context.canPop()) {
          HapticFeedback.mediumImpact();
          context.pop(
            LogServiceResult(
              savedOffline: true,
              snackbarMessage: context.l10n.commonSavedOffline,
              logs: state.savedLogs,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state.status == LogServiceStatus.savedOnline) {
          return _ServiceLoggedSuccessView(
            state: state,
            onDone: () {
              HapticFeedback.lightImpact();
              if (context.canPop()) {
                context.pop(
                  LogServiceResult(
                    savedOffline: false,
                    snackbarMessage: _onlineSnackbarText(state),
                    logs: state.savedLogs,
                  ),
                );
              }
            },
          );
        }

        return Scaffold(
          backgroundColor: c.stage,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          constraints.maxHeight - AppSpacing.md - AppSpacing.xl,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _WizardHeader(
                            step: state.step,
                            onBack: () => _handleBack(state),
                          ),
                          const SizedBox(height: AppSpacing.base),
                          _StepProgressBar(currentStep: state.step, total: 4),
                          const SizedBox(height: AppSpacing.base),
                          if (state.error != null) ...[
                            AppBanner(
                              type: AppBannerType.error,
                              message: failureMessage(
                                context.l10n,
                                state.error!,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.base),
                          ],
                          Expanded(
                            child: switch (state.step) {
                              1 => _buildStep1(context, state),
                              2 => _buildStep2(context, state),
                              3 => _buildStep3(context, state),
                              _ => _buildStep4(context, state),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  /// D1 · Log a service: what was done (Figma `48:212`).
  Widget _buildStep1(BuildContext context, LogServiceState state) {
    final c = context.colors;
    final primaryKeys = ServiceKey.values
        .where((k) => k.isPrimaryTile)
        .toList();
    final extraKeys = ServiceKey.values.where((k) => !k.isPrimaryTile).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.logWhatWasDone, style: AppTypography.display(c.ink)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.l10n.logPickEverything,
          style: AppTypography.body(c.muted),
        ),
        const SizedBox(height: AppSpacing.base),
        _ServiceTileGrid(
          keys: primaryKeys,
          selected: state.selectedServices,
          onToggle: (key) {
            HapticFeedback.selectionClick();
            context.read<LogServiceBloc>().add(LogServiceKeyToggled(key));
          },
        ),
        const SizedBox(height: AppSpacing.md),
        InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _showMoreServices = !_showMoreServices);
          },
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    _showMoreServices
                        ? context.l10n.logFewerServices
                        : context.l10n.logMoreServices,
                    style: AppTypography.label(c.accent),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _showMoreServices
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: c.accent,
                ),
              ],
            ),
          ),
        ),
        if (_showMoreServices) ...[
          const SizedBox(height: AppSpacing.sm),
          _ServiceTileGrid(
            keys: extraKeys,
            selected: state.selectedServices,
            onToggle: (key) {
              HapticFeedback.selectionClick();
              context.read<LogServiceBloc>().add(LogServiceKeyToggled(key));
            },
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const Spacer(),
        AppButton(
          label: context.l10n.commonNext,
          shakeTrigger: _shakeTrigger,
          onPressed: () {
            if (state.selectedServices.isEmpty && state.error != null) {
              setState(() => _shakeTrigger++);
            }
            context.read<LogServiceBloc>().add(
              const LogServiceStep1Submitted(),
            );
          },
        ),
      ],
    );
  }

  /// D2 / D2e · Log a service: when (Figma `51:274`, `51:296`).
  Widget _buildStep2(BuildContext context, LogServiceState state) {
    final c = context.colors;
    final selectedDate = state.serviceDate ?? DateTime.now();
    final hasError = state.dateInFuture;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.logWhenDone, style: AppTypography.h1(c.ink)),
        const SizedBox(height: AppSpacing.base),
        Text(context.l10n.logDateOfService, style: AppTypography.label(c.ink)),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: context.l10n.logDateOfService,
          value: formatDisplayDate(
            Localizations.localeOf(context),
            selectedDate,
          ),
          child: InkWell(
            key: const Key('service_date_picker_field'),
            onTap: () => _pickDate(state),
            borderRadius: BorderRadius.circular(AppRadii.lg),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: hasError ? c.overdue : c.line,
                  width: hasError ? 2 : 1.5,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatDisplayDate(
                        Localizations.localeOf(context),
                        selectedDate,
                      ),
                      style: AppTypography.body(c.ink),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: hasError ? c.overdue : c.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hasError
              ? context.l10n.errorFutureDate
              : context.l10n.logDateOnReceipt,
          style: AppTypography.small(hasError ? c.overdue : c.muted),
        ),
        const Spacer(),
        AppButton(
          label: context.l10n.commonNext,
          shakeTrigger: _shakeTrigger,
          onPressed: () {
            if (state.dateInFuture) {
              setState(() => _shakeTrigger++);
            }
            context.read<LogServiceBloc>().add(
              const LogServiceStep2Submitted(),
            );
          },
        ),
      ],
    );
  }

  /// D3 / D3c · Log a service: odometer + lower/jump confirmation (Figma `51:318`, `51:342`).
  Widget _buildStep3(BuildContext context, LogServiceState state) {
    final c = context.colors;
    final confirming = state.needsConfirmation;
    final hasError = state.odometerError != null;
    final latestKm = state.effectiveLatestKm;

    final String helperText;
    final Color helperColor;
    if (hasError) {
      helperText = odometerErrorText(
        context.l10n,
        state.odometerError!,
        serviceLog: true,
      );
      helperColor = c.overdue;
    } else if (confirming) {
      helperText =
          state.pendingConfirmationReason ==
              OdometerConfirmationReason.unusualJump
          ? context.l10n.logMuchHigher
          : context.l10n.logLower;
      helperColor = c.warn;
    } else if (latestKm != null) {
      final km = ServiceLogValidator.formatKm(latestKm);
      helperText = state.latestOdometerDate != null
          ? context.l10n.logOptionalLastReadingOn(
              km,
              formatDisplayDate(
                Localizations.localeOf(context),
                state.latestOdometerDate!,
              ),
            )
          : context.l10n.logOptionalLastReading(km);
      helperColor = c.muted;
    } else {
      helperText = context.l10n.logOptionalEnterKm;
      helperColor = c.muted;
    }

    final enteredKm =
        state.parsedOdometerKm ??
        ServiceLogValidator.parseOptionalOdometer(state.odometerText).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.logWhatOdometerSaid, style: AppTypography.h1(c.ink)),
        const SizedBox(height: AppSpacing.base),
        Text(
          context.l10n.logOdometerAtService,
          style: AppTypography.label(c.ink),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('service_odometer_input'),
          controller: _odometerController,
          focusNode: _odometerFocusNode,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d\s,]')),
          ],
          style: AppTypography.body(c.ink),
          onChanged: (value) {
            context.read<LogServiceBloc>().add(
              LogServiceOdometerChanged(value),
            );
          },
          decoration: InputDecoration(
            hintText: context.l10n.commonOdometerHint,
            hintStyle: AppTypography.body(c.muted),
            filled: true,
            fillColor: c.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              borderSide: BorderSide(
                color: hasError ? c.overdue : (confirming ? c.warn : c.line),
                width: (hasError || confirming) ? 2 : 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              borderSide: BorderSide(
                color: hasError ? c.overdue : (confirming ? c.warn : c.accent),
                width: 2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(helperText, style: AppTypography.small(helperColor)),
        if (confirming && enteredKm != null) ...[
          const SizedBox(height: AppSpacing.base),
          _OdometerConfirmationCard(
            enteredKm: enteredKm,
            latestKm: latestKm,
            latestDate: state.latestOdometerDate,
            reason: state.pendingConfirmationReason!,
            serverMessage: state.confirmationMessage,
            onConfirm: () {
              HapticFeedback.lightImpact();
              context.read<LogServiceBloc>().add(
                const LogServiceOdometerConfirmed(),
              );
            },
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        const Spacer(),
        if (confirming)
          AppButton(
            label: context.l10n.logChangeReading,
            shakeTrigger: _shakeTrigger,
            onPressed: () {
              context.read<LogServiceBloc>().add(
                const LogServiceOdometerConfirmationCleared(),
              );
              _odometerFocusNode.requestFocus();
            },
          )
        else ...[
          AppButton(
            label: context.l10n.commonNext,
            shakeTrigger: _shakeTrigger,
            onPressed: () {
              if (state.odometerError != null) {
                setState(() => _shakeTrigger++);
              }
              context.read<LogServiceBloc>().add(
                const LogServiceStep3Submitted(),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                context.read<LogServiceBloc>().add(
                  const LogServiceOdometerSkipped(),
                );
              },
              child: Text(
                context.l10n.logSkipDontKnow,
                style: AppTypography.label(c.accent),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// D4 · Log a service: check and save (Figma `51:373`).
  Widget _buildStep4(BuildContext context, LogServiceState state) {
    final c = context.colors;
    final includesOil = state.includesOilService;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          includesOil
              ? context.l10n.logOneLastQuestion
              : context.l10n.logCheckAndSave,
          style: AppTypography.h1(c.ink),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          includesOil
              ? context.l10n.logOilGradeQuestion
              : context.l10n.logReviewDetails,
          style: AppTypography.body(c.ink),
        ),
        if (includesOil) ...[
          const SizedBox(height: AppSpacing.base),
          AppOptionTile(
            label: context.l10n.commonYes,
            hint: context.l10n.logOilYesHint,
            selected: state.oilSpecAnswer == OilSpecAnswer.yes,
            onTap: () {
              HapticFeedback.selectionClick();
              context.read<LogServiceBloc>().add(
                const LogServiceOilSpecChanged(OilSpecAnswer.yes),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppOptionTile(
            label: context.l10n.commonNo,
            hint: context.l10n.logOilNoHint,
            selected: state.oilSpecAnswer == OilSpecAnswer.no,
            onTap: () {
              HapticFeedback.selectionClick();
              context.read<LogServiceBloc>().add(
                const LogServiceOilSpecChanged(OilSpecAnswer.no),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppOptionTile(
            label: context.l10n.commonNotSure,
            hint: context.l10n.logOilNotSureHint,
            selected: state.oilSpecAnswer == OilSpecAnswer.notSure,
            onTap: () {
              HapticFeedback.selectionClick();
              context.read<LogServiceBloc>().add(
                const LogServiceOilSpecChanged(OilSpecAnswer.notSure),
              );
            },
          ),
        ],
        const SizedBox(height: AppSpacing.base),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.banner),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.logYoureSaving,
                style: AppTypography.overline(c.muted),
              ),
              const SizedBox(height: 6),
              Text(_buildSummaryLine(state), style: AppTypography.small(c.ink)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        AppTextField(
          label: context.l10n.logNotes,
          controller: _notesController,
          hintText: context.l10n.logNotesHint,
          onChanged: (value) {
            context.read<LogServiceBloc>().add(LogServiceNotesChanged(value));
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        const Spacer(),
        AppButton(
          label: context.l10n.logSaveService,
          isLoading: state.isSubmitting,
          shakeTrigger: _shakeTrigger,
          onPressed: () {
            context.read<LogServiceBloc>().add(const LogServiceSubmitted());
          },
        ),
      ],
    );
  }

  String _buildSummaryLine(LogServiceState state) {
    final services = state.selectedServices
        .map((k) => serviceHistoryLabel(context.l10n, k))
        .join(', ');
    final date = formatDisplayDate(
      Localizations.localeOf(context),
      state.serviceDate ?? DateTime.now(),
    );
    final parts = <String>[
      services,
      date,
      if (state.parsedOdometerKm != null)
        '${ServiceLogValidator.formatKm(state.parsedOdometerKm!)} km',
    ];
    return parts.join(' · ');
  }
}

class _WizardHeader extends StatelessWidget {
  const _WizardHeader({required this.step, required this.onBack});

  final int step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Semantics(
          button: true,
          label: context.l10n.commonBack,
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
                onTap: onBack,
                customBorder: const CircleBorder(),
                child: Icon(Icons.chevron_left_rounded, size: 24, color: c.ink),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.logAService, style: AppTypography.label(c.ink)),
              Text(
                context.l10n.addStepOf(step),
                style: AppTypography.caption(c.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepProgressBar extends StatelessWidget {
  const _StepProgressBar({required this.currentStep, required this.total});

  final int currentStep;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (var i = 1; i <= total; i++) ...[
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: i <= currentStep ? c.accent : c.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          if (i < total) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _ServiceTileGrid extends StatelessWidget {
  const _ServiceTileGrid({
    required this.keys,
    required this.selected,
    required this.onToggle,
  });

  final List<ServiceKey> keys;
  final List<ServiceKey> selected;
  final ValueChanged<ServiceKey> onToggle;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    final rows = <Widget>[];
    for (var i = 0; i < keys.length; i += 2) {
      final first = keys[i];
      final second = i + 1 < keys.length ? keys[i + 1] : null;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ServiceCardTile(
                serviceKey: first,
                selected: selected.contains(first),
                onTap: () => onToggle(first),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: second != null
                  ? _ServiceCardTile(
                      serviceKey: second,
                      selected: selected.contains(second),
                      onTap: () => onToggle(second),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < keys.length) {
        rows.add(const SizedBox(height: gap));
      }
    }
    return Column(children: rows);
  }
}

class _ServiceCardTile extends StatelessWidget {
  const _ServiceCardTile({
    required this.serviceKey,
    required this.selected,
    required this.onTap,
  });

  final ServiceKey serviceKey;
  final bool selected;
  final VoidCallback onTap;

  IconData _iconFor(ServiceKey key) {
    return switch (key) {
      ServiceKey.engineOilAndFilter => Icons.oil_barrel_outlined,
      ServiceKey.engineOil => Icons.water_drop_outlined,
      ServiceKey.tyreRotation => Icons.directions_car_outlined,
      ServiceKey.brakeInspection => Icons.speed_outlined,
      ServiceKey.cabinAirFilter => Icons.air_outlined,
      ServiceKey.engineAirFilter => Icons.filter_alt_outlined,
      ServiceKey.brakeFluid => Icons.opacity_outlined,
      ServiceKey.other => Icons.build_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: serviceTileLabel(context.l10n, serviceKey),
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: selected
                  ? Border.all(color: c.accent, width: 2)
                  : Border.all(color: Colors.transparent, width: 2),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected ? c.accent : c.card,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    selected ? Icons.check_rounded : _iconFor(serviceKey),
                    size: 18,
                    color: selected ? c.onAccent : c.accent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  serviceTileLabel(context.l10n, serviceKey),
                  style: AppTypography.label(c.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// D3c · Lower mileage / unusual jump inline confirmation card (Figma `51:342`).
class _OdometerConfirmationCard extends StatelessWidget {
  const _OdometerConfirmationCard({
    required this.enteredKm,
    required this.latestKm,
    required this.latestDate,
    required this.reason,
    required this.serverMessage,
    required this.onConfirm,
  });

  final int enteredKm;
  final int? latestKm;
  final DateTime? latestDate;
  final OdometerConfirmationReason reason;
  final String? serverMessage;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enteredLabel = '${ServiceLogValidator.formatKm(enteredKm)} km';
    final latestLabel = latestKm != null
        ? '${ServiceLogValidator.formatKm(latestKm!)} km'
        : context.l10n.logYourLastReading;

    final title = reason == OdometerConfirmationReason.unusualJump
        ? context.l10n.logIsMuchHigher(enteredLabel, latestLabel)
        : context.l10n.logIsLower(enteredLabel, latestLabel);

    final String subtitle;
    if (latestKm != null) {
      subtitle = latestDate != null
          ? context.l10n.logLastReadingShortOn(
              latestLabel,
              formatShortDate(Localizations.localeOf(context), latestDate!),
            )
          : context.l10n.logLastReadingShort(latestLabel);
    } else {
      subtitle =
          (context.l10n.localeName == 'en' ? serverMessage : null) ??
          context.l10n.logDoubleCheck;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.warnTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text('!', style: AppTypography.captionBold(c.warn)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.label(c.ink)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.caption(c.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppButton(
            label: context.l10n.commonYesIsRight(enteredLabel),
            variant: AppButtonVariant.secondary,
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}

/// D6 · Service logged completion screen (Figma `101:703`).
class _ServiceLoggedSuccessView extends StatefulWidget {
  const _ServiceLoggedSuccessView({required this.state, required this.onDone});

  final LogServiceState state;
  final VoidCallback onDone;

  @override
  State<_ServiceLoggedSuccessView> createState() =>
      _ServiceLoggedSuccessViewState();
}

class _ServiceLoggedSuccessViewState extends State<_ServiceLoggedSuccessView>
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
    final state = widget.state;
    final reduceMotion = context.select(
      (ComfortCubit cubit) => cubit.state.reduceMotion,
    );

    final primaryService = state.selectedServices.isNotEmpty
        ? state.selectedServices
              .map((k) => serviceHistoryLabel(context.l10n, k))
              .join(', ')
        : context.l10n.logService;
    final dateLabel = formatDisplayDate(
      Localizations.localeOf(context),
      state.serviceDate ?? DateTime.now(),
    );
    final metaParts = <String>[
      dateLabel,
      if (state.parsedOdometerKm != null)
        '${ServiceLogValidator.formatKm(state.parsedOdometerKm!)} km',
      if (state.vehicleTitle.isNotEmpty) state.vehicleTitle,
    ];

    final subtitle =
        state.includesOilService && state.oilSpecAnswer == OilSpecAnswer.yes
        ? context.l10n.logOilUpToDateRefreshed
        : context.l10n.logHistoryUpdated;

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
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              const Spacer(),
              if (reduceMotion)
                burst
              else
                ScaleTransition(scale: _scale, child: burst),
              const SizedBox(height: AppSpacing.base),
              Text(
                context.l10n.logServiceLogged,
                textAlign: TextAlign.center,
                style: AppTypography.h1(c.ink),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.body(c.muted),
              ),
              const SizedBox(height: AppSpacing.base),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.banner),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(primaryService, style: AppTypography.label(c.ink)),
                    const SizedBox(height: 4),
                    Text(
                      metaParts.join(' · '),
                      style: AppTypography.caption(c.muted),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AppButton(
                label: context.l10n.commonDone,
                onPressed: widget.onDone,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
