import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/validation/odometer_input_error.dart';

import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_enums.dart';
import '../../domain/entities/vehicle_model_entity.dart';

class AddVehicleState extends Equatable {
  const AddVehicleState({
    this.step = 1,
    this.loadingCatalogue = false,
    this.catalogue = const [],
    this.isManual = false,
    this.make = '',
    this.model = '',
    this.modelYear,
    this.sourceMarket = SourceMarket.us,
    this.powertrain = Powertrain.petrol,
    this.bodyStyle = BodyStyle.sedan,
    this.drivingCondition = DrivingCondition.normal,
    this.odometerRaw = '',
    this.odometerError,
    this.handbookConfirmed = false,
    this.stepError,
    this.isSubmitting = false,
    this.submitFailure,
    this.createdVehicle,
    this.photoFailed = false,
  });

  final int step;
  final bool loadingCatalogue;
  final List<VehicleModelEntity> catalogue;
  final bool isManual;
  final String make;
  final String model;
  final int? modelYear;
  final SourceMarket sourceMarket;
  final Powertrain powertrain;
  final BodyStyle bodyStyle;
  final DrivingCondition drivingCondition;
  final String odometerRaw;
  final OdometerInputError? odometerError;
  final bool handbookConfirmed;
  final ValidationFailure? stepError;
  final bool isSubmitting;
  final Failure? submitFailure;
  final VehicleEntity? createdVehicle;

  /// The car was saved but its photo didn't upload; it shows the illustration.
  final bool photoFailed;

  List<String> get availableMakes {
    final makes = catalogue.map((e) => e.make).toSet().toList()..sort();
    return makes;
  }

  List<String> get availableModels {
    if (make.isEmpty) return const [];
    final models =
        catalogue
            .where((e) => e.make.toLowerCase() == make.toLowerCase())
            .map((e) => e.model)
            .toSet()
            .toList()
          ..sort();
    return models;
  }

  List<int> get availableYears {
    if (isManual) {
      final latest = DateTime.now().year + 1;
      return [for (var y = latest; y >= 1980; y--) y];
    }
    final matching = catalogue.where(
      (e) =>
          e.make.toLowerCase() == make.toLowerCase() &&
          e.model.toLowerCase() == model.toLowerCase(),
    );
    final years = <int>{};
    for (final entry in matching) {
      for (var y = entry.yearFrom; y <= entry.yearTo; y++) {
        years.add(y);
      }
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  /// Matching catalogue entry when not in manual mode.
  VehicleModelEntity? get matchedCatalogueEntry {
    if (isManual || modelYear == null) return null;
    for (final entry in catalogue) {
      if (entry.make.toLowerCase() == make.toLowerCase() &&
          entry.model.toLowerCase() == model.toLowerCase() &&
          entry.coversYear(modelYear!) &&
          entry.powertrains.contains(powertrain)) {
        return entry;
      }
    }
    return null;
  }

  AddVehicleState copyWith({
    int? step,
    bool? loadingCatalogue,
    List<VehicleModelEntity>? catalogue,
    bool? isManual,
    String? make,
    String? model,
    int? modelYear,
    bool clearModelYear = false,
    SourceMarket? sourceMarket,
    Powertrain? powertrain,
    BodyStyle? bodyStyle,
    DrivingCondition? drivingCondition,
    String? odometerRaw,
    OdometerInputError? odometerError,
    bool clearOdometerError = false,
    bool? handbookConfirmed,
    ValidationFailure? stepError,
    bool clearStepError = false,
    bool? isSubmitting,
    Failure? submitFailure,
    bool clearSubmitError = false,
    VehicleEntity? createdVehicle,
    bool? photoFailed,
  }) {
    return AddVehicleState(
      step: step ?? this.step,
      loadingCatalogue: loadingCatalogue ?? this.loadingCatalogue,
      catalogue: catalogue ?? this.catalogue,
      isManual: isManual ?? this.isManual,
      make: make ?? this.make,
      model: model ?? this.model,
      modelYear: clearModelYear ? null : (modelYear ?? this.modelYear),
      sourceMarket: sourceMarket ?? this.sourceMarket,
      powertrain: powertrain ?? this.powertrain,
      bodyStyle: bodyStyle ?? this.bodyStyle,
      drivingCondition: drivingCondition ?? this.drivingCondition,
      odometerRaw: odometerRaw ?? this.odometerRaw,
      odometerError: clearOdometerError
          ? null
          : (odometerError ?? this.odometerError),
      handbookConfirmed: handbookConfirmed ?? this.handbookConfirmed,
      stepError: clearStepError ? null : (stepError ?? this.stepError),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitFailure: clearSubmitError
          ? null
          : (submitFailure ?? this.submitFailure),
      createdVehicle: createdVehicle ?? this.createdVehicle,
      photoFailed: photoFailed ?? this.photoFailed,
    );
  }

  @override
  List<Object?> get props => [
    step,
    loadingCatalogue,
    catalogue,
    isManual,
    make,
    model,
    modelYear,
    sourceMarket,
    powertrain,
    bodyStyle,
    drivingCondition,
    odometerRaw,
    odometerError,
    handbookConfirmed,
    stepError,
    isSubmitting,
    submitFailure,
    createdVehicle,
    photoFailed,
  ];
}
