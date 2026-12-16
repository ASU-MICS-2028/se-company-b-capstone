import 'dart:typed_data';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/vehicles/data/models/vehicle_dto.dart';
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

  group('C5 photo (US-02, US-19)', () {
    final photo = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
    final withPhoto = VehicleDto.fromJson({
      'id': 10,
      'catalogue_id': 'V03',
      'make': 'Toyota',
      'model': 'Corolla',
      'model_year': 2025,
      'powertrain': 'petrol',
      'body_style': 'sedan',
      'source_market': 'US',
      'driving_condition': 'normal',
      'reminder_support': 'supported',
      'latest_odometer_km': 48000,
      'photo_updated_at': '2026-12-14T16:00:00Z',
    });

    Future<void> submitWithPhoto(AddVehicleBloc bloc) async {
      bloc.add(const AddVehicleCatalogueRequested());
      await Future<void>.delayed(Duration.zero);
      bloc
        ..add(const AddVehicleStepContinued())
        ..add(const AddVehicleStepContinued())
        ..add(const AddVehicleOdometerChanged('48000'))
        ..add(const AddVehicleStepContinued())
        ..add(AddVehicleSubmitted(photo: photo));
    }

    setUp(() {
      when(
        () => repository.listVehicleModels(),
      ).thenAnswer((_) async => const Success([v03]));
      when(
        () => repository.createVehicle(any()),
      ).thenAnswer((_) async => const Success(createdCorolla));
    });

    test('parses photo_updated_at', () {
      expect(withPhoto.hasPhoto, isTrue);
      expect(withPhoto.photoUpdatedAt, DateTime.utc(2026, 12, 14, 16));
      expect(createdCorolla.hasPhoto, isFalse);
    });

    blocTest<AddVehicleBloc, AddVehicleState>(
      'saves the car, then uploads its photo',
      build: () {
        when(
          () => repository.uploadPhoto(10, photo),
        ).thenAnswer((_) async => Success(withPhoto));
        return AddVehicleBloc(repository);
      },
      act: submitWithPhoto,
      verify: (bloc) {
        expect(bloc.state.createdVehicle, withPhoto);
        expect(bloc.state.photoFailed, isFalse);
        verify(() => repository.uploadPhoto(10, photo)).called(1);
      },
    );

    blocTest<AddVehicleBloc, AddVehicleState>(
      'keeps the saved car when the photo fails to upload',
      build: () {
        when(() => repository.uploadPhoto(10, photo)).thenAnswer(
          (_) async => const Err(NetworkFailure('offline')),
        );
        return AddVehicleBloc(repository);
      },
      act: submitWithPhoto,
      verify: (bloc) {
        expect(bloc.state.createdVehicle, createdCorolla);
        expect(bloc.state.photoFailed, isTrue);
        expect(bloc.state.submitFailure, isNull);
      },
    );
  });
}
