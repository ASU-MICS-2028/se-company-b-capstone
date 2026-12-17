import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle_inputs.dart';
import '../../domain/repositories/vehicles_repository.dart';
import '../../domain/utils/odometer_validator.dart';
import 'add_vehicle_event.dart';
import 'add_vehicle_state.dart';

class AddVehicleBloc extends Bloc<AddVehicleEvent, AddVehicleState> {
  AddVehicleBloc(this._repository) : super(const AddVehicleState()) {
    on<AddVehicleCatalogueRequested>(_onCatalogueRequested);
    on<AddVehicleManualModeToggled>(_onManualModeToggled);
    on<AddVehicleMakeChanged>(_onMakeChanged);
    on<AddVehicleModelChanged>(_onModelChanged);
    on<AddVehicleYearChanged>(_onYearChanged);
    on<AddVehicleSourceMarketChanged>(
      (e, emit) => emit(state.copyWith(sourceMarket: e.sourceMarket)),
    );
    on<AddVehiclePowertrainChanged>(
      (e, emit) => emit(state.copyWith(powertrain: e.powertrain)),
    );
    on<AddVehicleBodyStyleChanged>(
      (e, emit) => emit(state.copyWith(bodyStyle: e.bodyStyle)),
    );
    on<AddVehicleDrivingConditionChanged>(
      (e, emit) => emit(state.copyWith(drivingCondition: e.drivingCondition)),
    );
    on<AddVehicleOdometerChanged>(
      (e, emit) => emit(
        state.copyWith(odometerRaw: e.rawOdometer, clearOdometerError: true),
      ),
    );
    on<AddVehicleHandbookConfirmedChanged>(
      (e, emit) => emit(state.copyWith(handbookConfirmed: e.confirmed)),
    );
    on<AddVehicleStepContinued>(_onStepContinued);
    on<AddVehicleStepBacked>(_onStepBacked);
    on<AddVehicleSubmitted>(_onSubmitted);
  }

  final VehiclesRepository _repository;

  Future<void> _onCatalogueRequested(
    AddVehicleCatalogueRequested event,
    Emitter<AddVehicleState> emit,
  ) async {
    emit(state.copyWith(loadingCatalogue: true));
    final result = await _repository.listVehicleModels();
    switch (result) {
      case Success(:final value):
        if (value.isEmpty) {
          emit(
            state.copyWith(
              loadingCatalogue: false,
              catalogue: const [],
              isManual: true,
            ),
          );
          return;
        }
        // Pre-populate first catalogue entry if nothing chosen yet.
        final defaultEntry =
            value.where((m) => m.rulesSupported).firstOrNull ?? value.first;
        emit(
          state.copyWith(
            loadingCatalogue: false,
            catalogue: value,
            make: state.make.isEmpty ? defaultEntry.make : state.make,
            model: state.model.isEmpty ? defaultEntry.model : state.model,
            modelYear: state.modelYear ?? defaultEntry.yearTo,
            powertrain: defaultEntry.powertrains.isNotEmpty
                ? defaultEntry.powertrains.first
                : state.powertrain,
          ),
        );
      case Err():
        emit(
          state.copyWith(
            loadingCatalogue: false,
            isManual: state.catalogue.isEmpty,
          ),
        );
    }
  }

  void _onManualModeToggled(
    AddVehicleManualModeToggled event,
    Emitter<AddVehicleState> emit,
  ) {
    if (event.isManual) {
      emit(
        state.copyWith(
          isManual: true,
          make: '',
          model: '',
          clearModelYear: true,
          clearStepError: true,
        ),
      );
    } else {
      final first = state.catalogue.isNotEmpty ? state.catalogue.first : null;
      emit(
        state.copyWith(
          isManual: false,
          make: first?.make ?? '',
          model: first?.model ?? '',
          modelYear: first?.yearTo,
          clearStepError: true,
        ),
      );
    }
  }

  void _onMakeChanged(
    AddVehicleMakeChanged event,
    Emitter<AddVehicleState> emit,
  ) {
    if (state.isManual) {
      emit(state.copyWith(make: event.make, clearStepError: true));
      return;
    }
    final matching = state.catalogue
        .where((e) => e.make.toLowerCase() == event.make.toLowerCase())
        .toList();
    final nextModel = matching.isNotEmpty ? matching.first.model : '';
    final nextYear = matching.isNotEmpty ? matching.first.yearTo : null;
    emit(
      state.copyWith(
        make: event.make,
        model: nextModel,
        modelYear: nextYear,
        clearModelYear: nextYear == null,
        clearStepError: true,
      ),
    );
  }

  void _onModelChanged(
    AddVehicleModelChanged event,
    Emitter<AddVehicleState> emit,
  ) {
    if (state.isManual) {
      emit(state.copyWith(model: event.model, clearStepError: true));
      return;
    }
    final matching = state.catalogue
        .where(
          (e) =>
              e.make.toLowerCase() == state.make.toLowerCase() &&
              e.model.toLowerCase() == event.model.toLowerCase(),
        )
        .toList();
    int? latestYear;
    for (final m in matching) {
      if (latestYear == null || m.yearTo > latestYear) {
        latestYear = m.yearTo;
      }
    }
    emit(
      state.copyWith(
        model: event.model,
        modelYear: latestYear,
        clearModelYear: latestYear == null,
        clearStepError: true,
      ),
    );
  }

  void _onYearChanged(
    AddVehicleYearChanged event,
    Emitter<AddVehicleState> emit,
  ) {
    emit(state.copyWith(modelYear: event.year, clearStepError: true));
  }

  void _onStepContinued(
    AddVehicleStepContinued event,
    Emitter<AddVehicleState> emit,
  ) {
    if (state.step == 1) {
      final latestAllowed = DateTime.now().year + 1;
      if (state.make.trim().isEmpty || state.model.trim().isEmpty) {
        emit(
          state.copyWith(
            stepError: const ValidationFailure(
              'Enter both make and model',
              code: 'missing_make_model',
            ),
          ),
        );
        return;
      }
      if (state.modelYear == null ||
          state.modelYear! < 1980 ||
          state.modelYear! > latestAllowed) {
        emit(
          state.copyWith(
            stepError: ValidationFailure(
              'Choose a model year from 1980 to $latestAllowed',
              code: 'year_out_of_range',
              details: {'latest': latestAllowed},
            ),
          ),
        );
        return;
      }
      emit(state.copyWith(step: 2, clearStepError: true));
      return;
    }

    if (state.step == 2) {
      emit(state.copyWith(step: 3, clearStepError: true));
      return;
    }

    if (state.step == 3) {
      final odoError = OdometerValidator.validate(state.odometerRaw);
      if (odoError != null) {
        emit(state.copyWith(odometerError: odoError));
        return;
      }
      emit(state.copyWith(step: 4, clearOdometerError: true));
    }
  }

  void _onStepBacked(
    AddVehicleStepBacked event,
    Emitter<AddVehicleState> emit,
  ) {
    if (state.step > 1) {
      emit(
        state.copyWith(
          step: state.step - 1,
          clearStepError: true,
          clearSubmitError: true,
        ),
      );
    }
  }

  Future<void> _onSubmitted(
    AddVehicleSubmitted event,
    Emitter<AddVehicleState> emit,
  ) async {
    final odometerKm = OdometerValidator.parse(state.odometerRaw);
    if (odometerKm == null) {
      emit(
        state.copyWith(
          step: 3,
          odometerError: OdometerValidator.validate(state.odometerRaw),
        ),
      );
      return;
    }

    emit(state.copyWith(isSubmitting: true, clearSubmitError: true));
    final matched = state.matchedCatalogueEntry;
    final input = CreateVehicleInput(
      catalogueId: state.isManual ? null : matched?.catalogueId,
      make: state.make.trim(),
      model: state.model.trim(),
      modelYear: state.modelYear!,
      powertrain: state.powertrain,
      bodyStyle: state.bodyStyle,
      sourceMarket: state.sourceMarket,
      drivingCondition: state.drivingCondition,
      handbookConfirmed: state.handbookConfirmed,
      odometerKm: odometerKm,
    );

    final result = await _repository.createVehicle(input);
    switch (result) {
      case Success(:final value):
        var vehicle = value;
        var photoFailed = false;
        final photo = event.photo;
        if (photo != null) {
          // The car is saved either way; a failed photo falls back to the
          // illustration rather than losing the car.
          switch (await _repository.uploadPhoto(value.id, photo)) {
            case Success(value: final withPhoto):
              vehicle = withPhoto;
            case Err():
              photoFailed = true;
          }
        }
        emit(
          state.copyWith(
            isSubmitting: false,
            createdVehicle: vehicle,
            photoFailed: photoFailed,
            clearSubmitError: true,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(isSubmitting: false, submitFailure: failure));
    }
  }
}
