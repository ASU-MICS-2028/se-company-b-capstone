import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/vehicles/data/datasources/vehicles_remote_datasource.dart';
import 'package:autocare_mobile/features/vehicles/data/models/vehicle_dto.dart';
import 'package:autocare_mobile/features/vehicles/data/models/vehicle_model_dto.dart';
import 'package:autocare_mobile/features/vehicles/data/repositories/vehicles_repository_impl.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_entity.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_enums.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_inputs.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_model_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockVehiclesRemoteDataSource extends Mock
    implements VehiclesRemoteDataSource {}

void main() {
  late _MockVehiclesRemoteDataSource remote;
  late VehiclesRepositoryImpl repository;

  const sampleModel = VehicleModelDto(
    catalogueId: 'V03',
    make: 'Toyota',
    model: 'Corolla',
    yearFrom: 2020,
    yearTo: 2026,
    powertrains: [Powertrain.petrol],
    rulesSupported: true,
  );

  const sampleVehicle = VehicleDto(
    id: 1,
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

  const createInput = CreateVehicleInput(
    catalogueId: 'V03',
    make: 'Toyota',
    model: 'Corolla',
    modelYear: 2025,
    powertrain: Powertrain.petrol,
    bodyStyle: BodyStyle.sedan,
    sourceMarket: SourceMarket.us,
    odometerKm: 48000,
  );

  setUpAll(() {
    registerFallbackValue(createInput);
  });

  setUp(() {
    remote = _MockVehiclesRemoteDataSource();
    repository = VehiclesRepositoryImpl(remote);
  });

  test('listVehicleModels returns Success with catalogue entries', () async {
    when(
      () => remote.listVehicleModels(),
    ).thenAnswer((_) async => const [sampleModel]);

    final result = await repository.listVehicleModels();

    expect(result, isA<Success<List<VehicleModelEntity>>>());
    expect(
      (result as Success<List<VehicleModelEntity>>).value,
      const [sampleModel],
    );
  });

  test('createVehicle maps 400 catalogue_mismatch to ValidationFailure', () async {
    when(() => remote.createVehicle(any())).thenThrow(
      const ApiException(
        statusCode: 400,
        code: 'catalogue_mismatch',
        message: "V03 doesn't cover that year",
      ),
    );

    final result = await repository.createVehicle(createInput);

    expect(result, isA<Err<VehicleEntity>>());
    expect(
      (result as Err<VehicleEntity>).failure,
      const ValidationFailure(
        "V03 doesn't cover that year",
        code: 'catalogue_mismatch',
      ),
    );
  });

  test('listVehicles returns Success with VehicleEntity list', () async {
    when(
      () => remote.listVehicles(),
    ).thenAnswer((_) async => const [sampleVehicle]);

    final result = await repository.listVehicles();

    expect(result, isA<Success<List<VehicleEntity>>>());
    expect(
      (result as Success<List<VehicleEntity>>).value,
      const [sampleVehicle],
    );
  });

  test('listVehicles maps NetworkException to NetworkFailure', () async {
    when(
      () => remote.listVehicles(),
    ).thenThrow(const NetworkException('Offline'));

    final result = await repository.listVehicles();

    expect(result, isA<Err<List<VehicleEntity>>>());
    expect(
      (result as Err<List<VehicleEntity>>).failure,
      const NetworkFailure('Offline'),
    );
  });

  test('deleteVehicle succeeds with Success(null)', () async {
    when(() => remote.deleteVehicle(1)).thenAnswer((_) async {});

    final result = await repository.deleteVehicle(1);

    expect(result, isA<Success<void>>());
  });

  test('parseKmValue parses int, double, and Decimal strings', () {
    expect(parseKmValue(48000), 48000);
    expect(parseKmValue(56093.44), 56093);
    expect(parseKmValue('142000'), 142000);
    expect(parseKmValue('56093.44'), 56093);
    expect(parseKmValue(null), isNull);
  });
}
