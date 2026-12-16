import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/vehicles/data/models/vehicle_model_dto.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_entity.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_enums.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_inputs.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_bloc.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_event.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockVehiclesRepository extends Mock implements VehiclesRepository {}

void main() {
  late _MockVehiclesRepository repository;

  const v03 = VehicleModelDto(
    catalogueId: 'V03',
    make: 'Toyota',
    model: 'Corolla',
    yearFrom: 2020,
    yearTo: 2025,
    powertrains: [Powertrain.petrol],
    rulesSupported: true,
  );

  const createdCorolla = VehicleEntity(
    id: 10,
    catalogueId: 'V03',
    make: 'Toyota',
    model: 'Corolla',
    modelYear: 2025,
    powertrain: Powertrain.petrol,
    bodyStyle: BodyStyle.sedan,
    sourceMarket: SourceMarket.us,
    drivingCondition: DrivingCondition.normal,
    reminderSupport: ReminderSupport.supported,
    latestOdometerKm: 48000,
  );

  setUpAll(() {
    registerFallbackValue(
      const CreateVehicleInput(
        make: 'Toyota',
        model: 'Corolla',
        modelYear: 2025,
        powertrain: Powertrain.petrol,
        odometerKm: 48000,
      ),
    );
  });

  setUp(() {
    repository = _MockVehiclesRepository();
  });

  blocTest<AddVehicleBloc, AddVehicleState>(
    'loads catalogue, pre-populates first supported car, and validates odometer before step 4',
    build: () {
      when(
        () => repository.listVehicleModels(),
      ).thenAnswer((_) async => const Success([v03]));
      return AddVehicleBloc(repository);
    },
    act: (bloc) {
      bloc
        ..add(const AddVehicleCatalogueRequested())
        ..add(const AddVehicleStepContinued()) // 1 -> 2
        ..add(const AddVehicleStepContinued()) // 2 -> 3
        ..add(const AddVehicleOdometerChanged('-5'))
        ..add(const AddVehicleStepContinued()) // blocked!
        ..add(const AddVehicleOdometerChanged('48 000'))
        ..add(const AddVehicleStepContinued()); // 3 -> 4
    },
    verify: (bloc) {
      expect(bloc.state.step, 4);
      expect(bloc.state.make, 'Toyota');
      expect(bloc.state.model, 'Corolla');
      expect(bloc.state.modelYear, 2025);
      expect(bloc.state.matchedCatalogueEntry?.catalogueId, 'V03');
      expect(bloc.state.odometerError, isNull);
    },
  );

  blocTest<AddVehicleBloc, AddVehicleState>(
    'submits matched catalogue_id V03 and stores createdVehicle',
    build: () {
      when(
        () => repository.listVehicleModels(),
      ).thenAnswer((_) async => const Success([v03]));
      when(
        () => repository.createVehicle(any()),
      ).thenAnswer((_) async => const Success(createdCorolla));
      return AddVehicleBloc(repository);
    },
    act: (bloc) async {
      bloc.add(const AddVehicleCatalogueRequested());
      await Future<void>.delayed(Duration.zero);
      bloc
        ..add(const AddVehicleStepContinued())
        ..add(const AddVehicleStepContinued())
        ..add(const AddVehicleOdometerChanged('48000'))
        ..add(const AddVehicleHandbookConfirmedChanged(true))
        ..add(const AddVehicleStepContinued())
        ..add(const AddVehicleSubmitted());
    },
    verify: (bloc) {
      expect(bloc.state.createdVehicle, createdCorolla);
      verify(
        () => repository.createVehicle(
          const CreateVehicleInput(
            catalogueId: 'V03',
            make: 'Toyota',
            model: 'Corolla',
            modelYear: 2025,
            powertrain: Powertrain.petrol,
            bodyStyle: BodyStyle.sedan,
            sourceMarket: SourceMarket.us,
            drivingCondition: DrivingCondition.normal,
            handbookConfirmed: true,
            odometerKm: 48000,
          ),
        ),
      ).called(1);
    },
  );

  blocTest<AddVehicleBloc, AddVehicleState>(
    'step 1 reports a coded error when make and model are missing',
    build: () {
      when(
        () => repository.listVehicleModels(),
      ).thenAnswer((_) async => const Success([]));
      return AddVehicleBloc(repository);
    },
    act: (bloc) => bloc
      ..add(const AddVehicleCatalogueRequested())
      ..add(const AddVehicleStepContinued()),
    verify: (bloc) {
      expect(bloc.state.step, 1);
      expect(bloc.state.stepError?.code, 'missing_make_model');
    },
  );
}
