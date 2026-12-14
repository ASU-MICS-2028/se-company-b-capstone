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
              (next.submitError != null &&
                  next.submitError != prev.submitError),
          listener: (context, state) => setState(() => _shakeTrigger++),
          builder: (context, state) {
            if (state.createdVehicle != null) {
              return _VehicleAddedResultView(
                vehicle: state.createdVehicle!,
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
      Text('Which car is it?', style: AppTypography.h1(c.ink)),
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
          label: 'Make',
          controller: _makeController,
          hintText: 'e.g. Nissan',
          textInputAction: TextInputAction.next,
          onChanged: (v) => bloc.add(AddVehicleMakeChanged(v)),
        ),
        const SizedBox(height: AppSpacing.base),
        AppTextField(
          key: const Key('manual_model_field'),
          label: 'Model',
          controller: _modelController,
          hintText: 'e.g. Almera',
          textInputAction: TextInputAction.next,
          onChanged: (v) => bloc.add(AddVehicleModelChanged(v)),
        ),
        const SizedBox(height: AppSpacing.base),
        AppTextField(
          key: const Key('manual_year_field'),
          label: 'Model year',
          controller: _yearController,
          hintText: 'e.g. 2016',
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
          label: 'Make',
          value: state.make.isEmpty ? 'Choose make' : state.make,
          onTap: () => _pickOption<String>(
            context,
            title: 'Make',
            options: state.availableMakes,
            selected: state.make,
            labelOf: (v) => v,
            onPicked: (v) => bloc.add(AddVehicleMakeChanged(v)),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        _PickerField(
          key: const Key('catalogue_model_picker'),
          label: 'Model',
          value: state.model.isEmpty ? 'Choose model' : state.model,
          onTap: () => _pickOption<String>(
            context,
            title: 'Model',
            options: state.availableModels,
            selected: state.model,
            labelOf: (v) => v,
            onPicked: (v) => bloc.add(AddVehicleModelChanged(v)),
          ),
        ),
        const SizedBox(height: AppSpacing.base),
        _PickerField(
          key: const Key('catalogue_year_picker'),
          label: 'Model year',
          value: state.modelYear?.toString() ?? 'Choose year',
          onTap: () => _pickOption<int>(
            context,
            title: 'Model year',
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
        label: 'Continue',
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
                ? 'Choose from listed cars'
                : "My car isn't listed",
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
      Text('Where was it first sold?', style: AppTypography.h1(c.ink)),
      const SizedBox(height: 8),
      Text(
        "Schedules depend on this. Many cars in Ghana were first sold in the US or Canada. The sticker in the driver's door often says.",
        style: AppTypography.small(c.muted),
      ),
      const SizedBox(height: AppSpacing.base),
      _PickerField(
        key: const Key('source_market_picker'),
        label: 'First sold in',
        value: sourceMarketLabel(context.l10n, state.sourceMarket),
        onTap: () => _pickOption<SourceMarket>(
          context,
          title: 'First sold in',
          options: SourceMarket.values,
          selected: state.sourceMarket,
          labelOf: (v) => sourceMarketLabel(context.l10n, v),
          onPicked: (v) => bloc.add(AddVehicleSourceMarketChanged(v)),
        ),
      ),
      const SizedBox(height: AppSpacing.base),
      _PickerField(
        key: const Key('engine_body_picker'),
        label: 'Engine and body',
        value: engineBody,
        helperText:
            'Not sure? Choose "I don\'t know". We\'ll show "Schedule unknown" rather than guess.',
        onTap: () => _openEngineBodySheet(context, state),
      ),
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: 'Continue',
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
      Text('How far has it driven?', style: AppTypography.h1(c.ink)),
      const SizedBox(height: AppSpacing.base),
      AppTextField(
        key: const Key('add_vehicle_odometer_field'),
        label: 'Odometer (km)',
        controller: _odometerController,
        hintText: '53 000',
        helperText: 'The total on your dashboard, not the trip meter',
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
            'Where do I find this?',
            style: AppTypography.label(c.accent),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.base),
      AppCheckbox(
        checked: state.handbookConfirmed,
        label: "I've checked these details match my owner's manual",
        onChanged: (v) => bloc.add(AddVehicleHandbookConfirmedChanged(v)),
      ),
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: 'Continue',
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

  List<Widget> _buildStep4(BuildContext context, AddVehicleState state) {
    final c = context.colors;
    final bloc = context.read<AddVehicleBloc>();

    return [
      Text('Add a photo of your car', style: AppTypography.h1(c.ink)),
      const SizedBox(height: 8),
      Text(
        'Optional. Until you add one, we show an illustration of a similar car.',
        style: AppTypography.small(c.muted),
      ),
      const SizedBox(height: AppSpacing.base),
      if (state.submitError != null) ...[
        AppBanner(type: AppBannerType.error, message: state.submitError!),
        const SizedBox(height: AppSpacing.base),
      ],
      _DashedPhotoDrop(
        onTap: state.isSubmitting
            ? null
            : () {
                showAppSnackbar(
                  context,
                  'Photo upload is coming soon — saving with an illustration for now.',
                );
                bloc.add(const AddVehicleSubmitted());
              },
      ),
      const Spacer(),
      const SizedBox(height: AppSpacing.xl),
      AppButton(
        label: 'Take or choose a photo',
        isLoading: state.isSubmitting,
        shakeTrigger: _shakeTrigger,
        onPressed: () {
          showAppSnackbar(
            context,
            'Photo upload is coming soon — saving with an illustration for now.',
          );
          bloc.add(const AddVehicleSubmitted());
        },
      ),
      const SizedBox(height: AppSpacing.sm),
      Center(
        child: TextButton(
          onPressed: state.isSubmitting
              ? null
              : () => bloc.add(const AddVehicleSubmitted()),
          child: Text('Skip for now', style: AppTypography.label(c.accent)),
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
                    Text('Engine and body', style: AppTypography.h2(c.ink)),
                    const SizedBox(height: AppSpacing.base),
                    Text('Engine', style: AppTypography.label(c.ink)),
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
                    Text('Body style', style: AppTypography.label(c.ink)),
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
                      'Driving conditions',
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
                      label: 'Done',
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
              Text('Finding your odometer', style: AppTypography.h1(c.ink)),
              const SizedBox(height: AppSpacing.md),
              Text(
                '1. Turn the ignition on and look at the instrument cluster behind the steering wheel.\n\n'
                '2. Look for the total distance labelled ODO (not TRIP A or TRIP B, which reset).\n\n'
                '3. If your US-import car shows miles (mi), multiply by 1.61 to enter kilometres (for example, 30,000 mi ≈ 48,300 km).',
                style: AppTypography.small(c.muted),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Got it',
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
          label: 'Back',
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
            Text('Add a car', style: AppTypography.label(c.ink)),
            Text('Step $step of 4', style: AppTypography.caption(c.muted)),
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
                      '$value  ▾',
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
                  'Stand back so the whole car fits',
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
    required this.onGoToGarage,
    required this.onLogService,
  });

  final VehicleEntity vehicle;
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
                        Image.asset(
                          vehicleIllustrationAsset(vehicle),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(color: c.card),
                        ),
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
                              'Illustration of a similar car',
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
                    '${vehicle.shortTitle} added',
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
                                        ? 'Reminders supported'
                                        : 'Reminders limited',
                                    style: AppTypography.label(c.ink),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    supported
                                        ? "Following ${vehicle.make}'s guide for this car."
                                        : needsHandbookConfirmation
                                        ? "Confirm your details match your owner's manual to turn on reminders."
                                        : 'No verified schedule, so reminders are limited.',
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
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    supported
                                        ? 'Which guide?'
                                        : 'What still works?',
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
                                ? 'We use the official ${vehicle.make} ${vehicle.model} maintenance schedule (catalogue ${vehicle.catalogueId ?? "verified"}) and show the exact source on every reminder.'
                                : needsHandbookConfirmation
                                ? "Open Car details → Edit any time to confirm your owner's manual and enable reminders. Until then, you can still log services and find mechanics Nkenten has assessed."
                                : 'You can still record every service, keep your odometer history in one place, and find mechanics Nkenten has assessed.',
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
                                  'One more thing',
                                  style: AppTypography.label(c.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Log your last service so we know what's due.",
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
                      label: 'Log your last service',
                      onPressed: widget.onLogService,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: TextButton(
                        onPressed: widget.onGoToGarage,
                        child: Text(
                          'Go to garage',
                          style: AppTypography.label(c.accent),
                        ),
                      ),
                    ),
                  ] else ...[
                    AppButton(
                      label: 'Go to garage',
                      onPressed: widget.onGoToGarage,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: TextButton(
                        onPressed: widget.onLogService,
                        child: Text(
                          'Log a service',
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
