import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/comfort/comfort_cubit.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../service_logs/presentation/pages/log_service_page.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_enums.dart';
import '../bloc/add_vehicle_bloc.dart';
import '../bloc/add_vehicle_event.dart';
import '../bloc/add_vehicle_state.dart';
import '../widgets/photo_source_sheet.dart';
import '../widgets/vehicle_artwork.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/l10n.dart';
import '../../../../l10n/failure_messages.dart';

/// Section C Add a Car wizard: C1 → C2 → C3/C4 → C5 → C6/C7.
class AddVehiclePage extends StatefulWidget {
  const AddVehiclePage({super.key});

  @override
  State<AddVehiclePage> createState() => _AddVehiclePageState();
}

class _AddVehiclePageState extends State<AddVehiclePage> {
  final _makeController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _odometerController = TextEditingController();
  int _shakeTrigger = 0;

  @override
  void dispose() {
    _makeController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _odometerController.dispose();
    super.dispose();
  }

  void _handleBack(BuildContext context, AddVehicleState state) {
    if (state.step > 1) {
      context.read<AddVehicleBloc>().add(const AddVehicleStepBacked());
    } else if (context.canPop()) {
      context.pop(false);
    } else {
      context.go(AppRoutes.garage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: BlocConsumer<AddVehicleBloc, AddVehicleState>(
          listenWhen: (prev, next) =>
              (next.stepError != null && next.stepError != prev.stepError) ||
              (next.odometerError != null &&
                  next.odometerError != prev.odometerError) ||
              (next.submitFailure != null &&
                  next.submitFailure != prev.submitFailure),
          listener: (context, state) => setState(() => _shakeTrigger++),
          builder: (context, state) {
            if (state.createdVehicle != null) {
              return _VehicleAddedResultView(
                vehicle: state.createdVehicle!,
                photoFailed: state.photoFailed,
                onGoToGarage: () {
                  if (context.canPop()) {
                    context.pop(true);
                  } else {
                    context.go(AppRoutes.garage);
                  }
                },
                onLogService: () async {
                  final vehicle = state.createdVehicle!;
                  final result = await context.push<LogServiceResult>(
                    AppRoutes.logServicePath(vehicle.id),
                    extra: LogServiceRouteArgs(
                      vehicleTitle: vehicle.displayTitle,
                      latestOdometerKm: vehicle.latestOdometerKm,
                      latestOdometerDate: vehicle.latestOdometerAt,
                    ),
                  );
                  if (!context.mounted) return;
                  if (result != null) {
                    showAppSnackbar(context, result.snackbarMessage);
                  }
                  if (context.canPop()) {
                    context.pop(true);
                  } else {
                    context.go(AppRoutes.garage);
                  }
                },
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.base,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - AppSpacing.xl * 2,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _WizardHeader(
                            step: state.step,
                            onBack: () => _handleBack(context, state),
                          ),
                          const SizedBox(height: AppSpacing.base),
                          _WizardProgressBar(step: state.step),
                          const SizedBox(height: AppSpacing.lg),
                          if (state.step == 1)
                            ..._buildStep1(context, state)
                          else if (state.step == 2)
                            ..._buildStep2(context, state)
                          else if (state.step == 3)
                            ..._buildStep3(context, state)
                          else
                            ..._buildStep4(context, state),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildStep1(BuildContext context, AddVehicleState state) {
    final c = context.colors;
    final bloc = context.read<AddVehicleBloc>();

    return [
      Text(context.l10n.addWhichCar, style: AppTypography.h1(c.ink)),
      const SizedBox(height: AppSpacing.base),
      if (state.stepError != null) ...[
        AppBanner(
          type: AppBannerType.error,
          message: failureMessage(context.l10n, state.stepError!),
        ),
        const SizedBox(height: AppSpacing.base),
      ],
      if (state.loadingCatalogue) ...[
        const AppSkeletonBlock(height: 52, radius: AppRadii.field),
        const SizedBox(height: AppSpacing.base),
        const AppSkeletonBlock(height: 52, radius: AppRadii.field),
        const SizedBox(height: AppSpacing.base),
        const AppSkeletonBlock(height: 52, radius: AppRadii.field),
      ] else if (state.isManual) ...[
        AppTextField(
          key: const Key('manual_make_field'),
          label: context.l10n.vehicleMake,
          controller: _makeController,
          hintText: context.l10n.addMakeHint,
          textInputAction: TextInputAction.next,
          onChanged: (v) => bloc.add(AddVehicleMakeChanged(v)),
        ),
        const SizedBox(height: AppSpacing.base),
        AppTextField(
          key: const Key('manual_model_field'),
          label: context.l10n.vehicleModel,
          controller: _modelController,
          hintText: context.l10n.addModelHint,
          textInputAction: TextInputAction.next,
          onChanged: (v) => bloc.add(AddVehicleModelChanged(v)),
        ),
        const SizedBox(height: AppSpacing.base),
        AppTextField(
          key: const Key('manual_year_field'),
          label: context.l10n.vehicleModelYear,
          controller: _yearController,
          hintText: context.l10n.addYearHint,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (v) {
            final parsed = int.tryParse(v);
            if (parsed != null) {
              bloc.add(AddVehicleYearChanged(parsed));
            }
          },
        ),
      ] else ...[
        _PickerField(
          key: const Key('catalogue_make_picker'),
          label: context.l10n.vehicleMake,
          value: state.make.isEmpty ? context.l10n.addChooseMake : state.make,
          onTap: () => _pickOption<String>(
            context,
            title: context.l10n.vehicleMake,
            options: state.availableMakes,
            selected: state.make,
            labelOf: (v) => v,
            onPicked: (v) => bloc.add(AddVehicleMakeChanged(v)),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        _PickerField(
          key: const Key('catalogue_model_picker'),
          label: context.l10n.vehicleModel,
          value: state.model.isEmpty
              ? context.l10n.addChooseModel
              : state.model,
          onTap: () => _pickOption<String>(
            context,
            title: context.l10n.vehicleModel,
            options: state.availableModels,
            selected: state.model,
            labelOf: (v) => v,
            onPicked: (v) => bloc.add(AddVehicleModelChanged(v)),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        _PickerField(
          key: const Key('catalogue_year_picker'),
          label: context.l10n.vehicleModelYear,
          value: state.modelYear?.toString() ?? context.l10n.addChooseYear,
          onTap: () => _pickOption<int>(
            context,
            title: context.l10n.vehicleModelYear,
            options: state.availableYears,
            selected: state.modelYear,
            labelOf: (v) => v.toString(),
            onPicked: (v) => bloc.add(AddVehicleYearChanged(v)),
          ),
        ),
      ],
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: context.l10n.commonContinue,
        shakeTrigger: _shakeTrigger,
        onPressed: () {
          if (state.stepError != null) {
            setState(() => _shakeTrigger++);
          }
          bloc.add(const AddVehicleStepContinued());
        },
      ),
      const SizedBox(height: AppSpacing.sm),
      Center(
        child: TextButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            final toManual = !state.isManual;
            if (toManual) {
              _makeController.clear();
              _modelController.clear();
              _yearController.clear();
            }
            bloc.add(AddVehicleManualModeToggled(toManual));
          },
          child: Text(
            state.isManual && state.catalogue.isNotEmpty
                ? context.l10n.addChooseListed
                : context.l10n.addNotListed,
            style: AppTypography.label(c.accent),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildStep2(BuildContext context, AddVehicleState state) {
    final c = context.colors;
    final bloc = context.read<AddVehicleBloc>();
    final engineBody =
        '${powertrainLabel(context.l10n, state.powertrain)} · ${bodyStyleLabel(context.l10n, state.bodyStyle)}';

    return [
      Text(context.l10n.addWhereSold, style: AppTypography.h1(c.ink)),
      const SizedBox(height: 8),
      Text(context.l10n.addWhereSoldBody, style: AppTypography.small(c.muted)),
      const SizedBox(height: AppSpacing.base),
      _PickerField(
        key: const Key('source_market_picker'),
        label: context.l10n.vehicleFirstSoldIn,
        value: sourceMarketLabel(context.l10n, state.sourceMarket),
        onTap: () => _pickOption<SourceMarket>(
          context,
          title: context.l10n.vehicleFirstSoldIn,
          options: SourceMarket.values,
          selected: state.sourceMarket,
          labelOf: (v) => sourceMarketLabel(context.l10n, v),
          onPicked: (v) => bloc.add(AddVehicleSourceMarketChanged(v)),
        ),
      ),
      const SizedBox(height: AppSpacing.base),
      _PickerField(
        key: const Key('engine_body_picker'),
        label: context.l10n.addEngineAndBody,
        value: engineBody,
        helperText: context.l10n.addEngineBodyHelper,
        onTap: () => _openEngineBodySheet(context, state),
      ),
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: context.l10n.commonContinue,
        shakeTrigger: _shakeTrigger,
        onPressed: () {
          if (state.stepError != null) {
            setState(() => _shakeTrigger++);
          }
          bloc.add(const AddVehicleStepContinued());
        },
      ),
    ];
  }

  List<Widget> _buildStep3(BuildContext context, AddVehicleState state) {
    final c = context.colors;
    final bloc = context.read<AddVehicleBloc>();

    return [
      Text(context.l10n.addHowFar, style: AppTypography.h1(c.ink)),
      const SizedBox(height: AppSpacing.base),
      AppTextField(
        key: const Key('add_vehicle_odometer_field'),
        label: context.l10n.addOdometerKm,
        controller: _odometerController,
        hintText: '53 000',
        helperText: context.l10n.addOdometerHelper,
        errorText: state.odometerError == null
            ? null
            : odometerErrorText(context.l10n, state.odometerError!),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        textInputAction: TextInputAction.done,
        onChanged: (v) => bloc.add(AddVehicleOdometerChanged(v)),
      ),
      const SizedBox(height: AppSpacing.sm),
      Center(
        child: TextButton(
          onPressed: () => _showOdometerHelpSheet(context),
          child: Text(
            context.l10n.addWhereFind,
            style: AppTypography.label(c.accent),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.base),
      AppCheckbox(
        checked: state.handbookConfirmed,
        label: context.l10n.vehicleManualCheckbox,
        onChanged: (v) => bloc.add(AddVehicleHandbookConfirmedChanged(v)),
      ),
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: context.l10n.commonContinue,
        shakeTrigger: _shakeTrigger,
        onPressed: () {
          if (state.stepError != null) {
            setState(() => _shakeTrigger++);
          }
          bloc.add(const AddVehicleStepContinued());
        },
      ),
    ];
  }

  /// C5: pick a photo, then save the car with it. Backing out of the picker
  /// leaves the driver on this step, so they can try again or skip.
  Future<void> _addWithPhoto(BuildContext context, AddVehicleBloc bloc) async {
    final photo = await pickCarPhoto(context);
    if (photo == null) return;
    bloc.add(AddVehicleSubmitted(photo: photo));
  }

  List<Widget> _buildStep4(BuildContext context, AddVehicleState state) {
    final c = context.colors;
    final bloc = context.read<AddVehicleBloc>();

    return [
      Text(context.l10n.addPhotoTitle, style: AppTypography.h1(c.ink)),
      const SizedBox(height: 8),
      Text(context.l10n.addPhotoBody, style: AppTypography.small(c.muted)),
      const SizedBox(height: AppSpacing.base),
      if (state.submitFailure != null) ...[
        AppBanner(
          type: AppBannerType.error,
          message: failureMessage(context.l10n, state.submitFailure!),
        ),
        const SizedBox(height: AppSpacing.base),
      ],
      _DashedPhotoDrop(
        onTap: state.isSubmitting ? null : () => _addWithPhoto(context, bloc),
      ),
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: context.l10n.addTakePhoto,
        isLoading: state.isSubmitting,
        shakeTrigger: _shakeTrigger,
        onPressed: () => _addWithPhoto(context, bloc),
      ),
      const SizedBox(height: AppSpacing.sm),
      Center(
        child: TextButton(
          onPressed: state.isSubmitting
              ? null
              : () => bloc.add(const AddVehicleSubmitted()),
          child: Text(
            context.l10n.addSkipForNow,
            style: AppTypography.label(c.accent),
          ),
        ),
      ),
    ];
  }

  Future<void> _pickOption<T>(
    BuildContext context, {
    required String title,
    required List<T> options,
    required T? selected,
    required String Function(T) labelOf,
    required ValueChanged<T> onPicked,
  }) async {
    if (options.isEmpty) return;
    final c = context.colors;
    HapticFeedback.selectionClick();
    final picked = await showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      backgroundColor: c.stage,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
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
              Text(title, style: AppTypography.h2(c.ink)),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: c.line),
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final isCurrent = option == selected;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        labelOf(option),
                        style: AppTypography.body(c.ink),
                      ),
                      trailing: isCurrent
                          ? Icon(Icons.check_rounded, color: c.accent)
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(option),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (picked != null) {
      onPicked(picked);
    }
  }

  Future<void> _openEngineBodySheet(
    BuildContext context,
    AddVehicleState state,
  ) async {
    final c = context.colors;
    final bloc = context.read<AddVehicleBloc>();
    var powertrain = state.powertrain;
    var bodyStyle = state.bodyStyle;
    var drivingCondition = state.drivingCondition;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.stage,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: SingleChildScrollView(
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
                      context.l10n.addEngineAndBody,
                      style: AppTypography.h2(c.ink),
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(
                      context.l10n.vehicleEngine,
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final p in Powertrain.values)
                          ChoiceChip(
                            label: Text(powertrainLabel(context.l10n, p)),
                            selected: powertrain == p,
                            onSelected: (_) {
                              setModalState(() => powertrain = p);
                              bloc.add(AddVehiclePowertrainChanged(p));
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(
                      context.l10n.vehicleBodyStyle,
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final b in BodyStyle.values)
                          ChoiceChip(
                            label: Text(bodyStyleLabel(context.l10n, b)),
                            selected: bodyStyle == b,
                            onSelected: (_) {
                              setModalState(() => bodyStyle = b);
                              bloc.add(AddVehicleBodyStyleChanged(b));
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.base),
                    Text(
                      context.l10n.vehicleDrivingConditions,
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in DrivingCondition.values)
                          ChoiceChip(
                            label: Text(drivingConditionLabel(context.l10n, d)),
                            selected: drivingCondition == d,
                            onSelected: (_) {
                              setModalState(() => drivingCondition = d);
                              bloc.add(AddVehicleDrivingConditionChanged(d));
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: context.l10n.commonDone,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showOdometerHelpSheet(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.stage,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
      ),
      builder: (sheetContext) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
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
                context.l10n.addFindingOdometer,
                style: AppTypography.h1(c.ink),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.addOdometerHelpBody,
                style: AppTypography.small(c.muted),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: context.l10n.commonGotIt,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        );
      },
    );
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
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.addACar, style: AppTypography.label(c.ink)),
            Text(
              context.l10n.addStepOf(step),
              style: AppTypography.caption(c.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _WizardProgressBar extends StatelessWidget {
  const _WizardProgressBar({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (var i = 1; i <= 4; i++) ...[
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: i <= step ? c.accent : c.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          if (i < 4) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.helperText,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label(c.ink)),
        const SizedBox(height: 6),
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.field),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.field),
            child: Container(
              height: 52,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.field),
                border: Border.all(color: c.line, width: 1.5),
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      '$value  ▾', // l10n-ignore
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body(c.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: 6),
          Text(helperText!, style: AppTypography.small(c.muted)),
        ],
      ],
    );
  }
}

class _DashedPhotoDrop extends StatelessWidget {
  const _DashedPhotoDrop({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      painter: _DashedRectPainter(color: c.line, radius: 20),
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.stage,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 20,
                    color: c.accent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.l10n.addStandBack,
                  style: AppTypography.small(c.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dash = 7.0;
    const gap = 5.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) =>
      old.color != color || old.radius != radius;
}

/// C6 (reminders supported) & C7 (reminders limited) confirmation screen.
class _VehicleAddedResultView extends StatefulWidget {
  const _VehicleAddedResultView({
    required this.vehicle,
    this.photoFailed = false,
    required this.onGoToGarage,
    required this.onLogService,
  });

  final VehicleEntity vehicle;
  final bool photoFailed;
  final VoidCallback onGoToGarage;
  final VoidCallback onLogService;

  @override
  State<_VehicleAddedResultView> createState() =>
      _VehicleAddedResultViewState();
}

class _VehicleAddedResultViewState extends State<_VehicleAddedResultView> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    AppHaptics.celebrateStep(1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vehicle = widget.vehicle;
    final supported = vehicle.isRemindersSupported;
    final needsHandbookConfirmation =
        !supported && !vehicle.isManual && !vehicle.handbookConfirmed;
    final reduceMotion = context.select(
      (ComfortCubit cubit) => cubit.state.reduceMotion,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - AppSpacing.xl * 2,
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.photoFailed) ...[
                    const AppBanner(
                      type: AppBannerType.warning,
                      message:
                          "Your car is saved, but the photo didn't upload. "
                          'We show an illustration for now.',
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.card,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        VehicleImage(vehicle: vehicle),
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Text(
                              context.l10n.addIllustration,
                              style: AppTypography.caption(c.ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (supported) ...[
                    const SizedBox(height: AppSpacing.base),
                    Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: reduceMotion ? 1.0 : 0.6,
                          end: 1.0,
                        ),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                        builder: (context, value, child) =>
                            Transform.scale(scale: value, child: child),
                        child: SvgPicture.asset(
                          'assets/images/success_burst.svg',
                          width: 104,
                          height: 104,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.base),
                  Text(
                    context.l10n.addCarAdded(vehicle.shortTitle),
                    style: AppTypography.h1(c.ink),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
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
                              size: 36,
                              backgroundColor: supported ? c.okTint : c.stage,
                              foregroundColor: supported ? c.ok : c.muted,
                              icon: supported ? Icons.check_rounded : null,
                              symbol: supported ? null : '?',
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    supported
                                        ? context.l10n.vehicleRemindersSupported
                                        : context.l10n.vehicleRemindersLimited,
                                    style: AppTypography.label(c.ink),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    supported
                                        ? context.l10n.addFollowingGuide(
                                            vehicle.make,
                                          )
                                        : needsHandbookConfirmation
                                        ? context.l10n.addConfirmManual
                                        : context.l10n.addNoVerifiedSchedule,
                                    style: AppTypography.small(c.muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => setState(() => _expanded = !_expanded),
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                          child: Padding(
                            // 12 + 20 + 12 = a 44 dp tap target (NFR-04).
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    supported
                                        ? context.l10n.addWhichGuide
                                        : context.l10n.addWhatStillWorks,
                                    style: AppTypography.label(c.accent),
                                  ),
                                ),
                                Icon(
                                  _expanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: c.accent,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_expanded) ...[
                          Text(
                            supported
                                ? context.l10n.addWhichGuideBody(
                                    vehicle.make,
                                    vehicle.model,
                                    vehicle.catalogueId ??
                                        context.l10n.addCatalogueVerified,
                                  )
                                : needsHandbookConfirmation
                                ? context.l10n.addConfirmLaterBody
                                : context.l10n.addStillWorksBody,
                            style: AppTypography.small(c.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (supported) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(AppRadii.banner),
                        boxShadow: AppShadows.card,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusSymbolCircle(
                            size: 36,
                            backgroundColor: c.stage,
                            foregroundColor: c.muted,
                            symbol: 'i',
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.addOneMoreThing,
                                  style: AppTypography.label(c.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.l10n.addLogLastServiceBody,
                                  style: AppTypography.small(c.muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  const SizedBox(height: AppSpacing.xl),
                  if (supported) ...[
                    AppButton(
                      label: context.l10n.addLogLastService,
                      onPressed: widget.onLogService,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: TextButton(
                        onPressed: widget.onGoToGarage,
                        child: Text(
                          context.l10n.addGoToGarage,
                          style: AppTypography.label(c.accent),
                        ),
                      ),
                    ),
                  ] else ...[
                    AppButton(
                      label: context.l10n.addGoToGarage,
                      onPressed: widget.onGoToGarage,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: TextButton(
                        onPressed: widget.onLogService,
                        child: Text(
                          context.l10n.logAService,
                          style: AppTypography.label(c.accent),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
