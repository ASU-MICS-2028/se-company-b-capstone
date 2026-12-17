import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/cubit/account_cubit.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_entity.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_enums.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_inputs.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_model_entity.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_reminder_summary.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_bloc.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/garage_cubit.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/vehicle_detail_cubit.dart';
import 'package:flutter/material.dart';
import 'package:autocare_mobile/features/vehicles/presentation/widgets/vehicle_artwork.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../helpers/phone_size.dart';
import '../../../../helpers/a11y.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;
}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockVehiclesRepository extends Mock implements VehiclesRepository {}

void main() {
  late _InMemoryTokenStorage storage;
  late SessionCubit sessionCubit;
  late _MockAuthRepository authRepository;
  late _MockVehiclesRepository vehiclesRepository;

  const v03 = VehicleModelEntity(
    catalogueId: 'V03',
    make: 'Toyota',
    model: 'Corolla',
    yearFrom: 2020,
    yearTo: 2025,
    powertrains: [Powertrain.petrol],
    rulesSupported: true,
  );

  const corolla2025 = VehicleEntity(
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

  const corolla2014 = VehicleEntity(
    id: 2,
    catalogueId: 'V01',
    make: 'Toyota',
    model: 'Corolla',
    modelYear: 2014,
    powertrain: Powertrain.petrol,
    bodyStyle: BodyStyle.sedan,
    sourceMarket: SourceMarket.unknown,
    drivingCondition: DrivingCondition.unknown,
    handbookConfirmed: true,
    reminderSupport: ReminderSupport.limited,
    latestOdometerKm: 142000,
  );

  const corolla2025Unconfirmed = VehicleEntity(
    id: 4,
    catalogueId: 'V03',
    make: 'Toyota',
    model: 'Corolla',
    modelYear: 2025,
    powertrain: Powertrain.petrol,
    bodyStyle: BodyStyle.sedan,
    sourceMarket: SourceMarket.us,
    drivingCondition: DrivingCondition.normal,
    handbookConfirmed: false,
    reminderSupport: ReminderSupport.limited,
    latestOdometerKm: 48000,
  );

  const manualAlmera = VehicleEntity(
    id: 3,
    catalogueId: null,
    make: 'Nissan',
    model: 'Almera',
    modelYear: 2016,
    powertrain: Powertrain.petrol,
    bodyStyle: BodyStyle.sedan,
    sourceMarket: SourceMarket.us,
    drivingCondition: DrivingCondition.normal,
    reminderSupport: ReminderSupport.limited,
    latestOdometerKm: 95000,
  );

  const overdueTyres = VehicleReminderItemEntity(
    ruleId: 'R03',
    serviceKey: 'tyre_rotation',
    label: 'Rotate your tyres',
    status: VehicleReminderStatus.overdue,
    stateLabel: 'Overdue',
    explanation: 'Past the 8,000 km interval.',
  );

  const approachingOil = VehicleReminderItemEntity(
    ruleId: 'R01',
    serviceKey: 'engine_oil_and_filter',
    label: 'Engine oil and filter',
    status: VehicleReminderStatus.approaching,
    stateLabel: 'Approaching · due by 1 Jun 2027',
    intervalKm: 16093,
    lastServiceOdometerKm: 40000,
    currentOdometerKm: 53000,
    explanation: '81% of oil interval used.',
  );

  GoRouter buildRouter() {
    return AppRouter.create(
      sessionCubit: sessionCubit,
      authBlocFactory: () =>
          AuthBloc(authRepository: authRepository, sessionCubit: sessionCubit),
      accountCubitFactory: () => AccountCubit(
        authRepository: authRepository,
        sessionCubit: sessionCubit,
      ),
      garageCubitFactory: () => GarageCubit(vehiclesRepository),
      vehicleDetailCubitFactory: () => VehicleDetailCubit(vehiclesRepository),
      addVehicleBlocFactory: () => AddVehicleBloc(vehiclesRepository),
    );
  }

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
    registerFallbackValue(const UpdateVehicleInput());
  });

  setUp(() {
    storage = _InMemoryTokenStorage();
    sessionCubit = SessionCubit(storage);
    authRepository = _MockAuthRepository();
    vehiclesRepository = _MockVehiclesRepository();

    when(() => authRepository.getCurrentUser()).thenAnswer(
      (_) async => const Success(
        UserEntity(
          id: 1,
          fullName: 'Ama Mensah',
          email: 'ama@example.com',
          role: 'driver',
        ),
      ),
    );
    when(
      () => vehiclesRepository.listVehicleModels(),
    ).thenAnswer((_) async => const Success([v03]));
    when(
      () => vehiclesRepository.listVehicleReminders(any()),
    ).thenAnswer((_) async => const Success([overdueTyres, approachingOil]));
  });

  tearDown(() async {
    await sessionCubit.close();
  });

  testWidgets(
    'B1 empty garage -> C1..C5 wizard -> C6 reminders supported (AT-US02-1b)',
    (tester) async {
      var listCalls = 0;
      when(() => vehiclesRepository.listVehicles()).thenAnswer((_) async {
        listCalls++;
        return Success(listCalls == 1 ? const [] : const [corolla2025]);
      });
      when(
        () => vehiclesRepository.createVehicle(any()),
      ).thenAnswer((_) async => const Success(corolla2025));

      await sessionCubit.signedIn('tok', firstName: 'Ama');
      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // B1 Empty garage
      expect(find.text('Hi Ama'), findsOneWidget);
      expect(find.text('Add your first car'), findsOneWidget);

      await tester.tap(find.text('Add a car'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // C1 Which car (pre-selected Toyota Corolla 2025)
      expect(find.text('Which car is it?'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // C2 Where it was sold
      expect(find.text('Where was it first sold?'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // C3 Odometer validation checks (AT-US02-3a, 3b, 3c)
      expect(find.text('How far has it driven?'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the odometer reading'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('add_vehicle_odometer_field')),
        '-5',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text("Odometer can't be negative"), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('add_vehicle_odometer_field')),
        '1000001',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter whole kilometres from 0 to 1,000,000'),
        findsOneWidget,
      );

      // US-03 help sheet
      await tester.tap(find.text('Where do I find this?'));
      await tester.pumpAndSettle();
      expect(find.text('Finding your odometer'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      // Valid odometer
      await tester.enterText(
        find.byKey(const Key('add_vehicle_odometer_field')),
        '48 000',
      );
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // C5 Photo (optional) -> Skip for now
      expect(find.text('Add a photo of your car'), findsOneWidget);
      await tester.ensureVisible(find.text('Skip for now'));
      await tester.tap(find.text('Skip for now'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // C6 Reminders supported
      expect(find.text('Corolla 2025 added'), findsOneWidget);
      expect(find.text('Reminders supported'), findsOneWidget);

      await tester.ensureVisible(find.text('Go to garage'));
      await tester.tap(find.text('Go to garage'));
      await tester.pumpAndSettle();

      // The garage lists the new car with its reminder status.
      expect(find.text('Toyota Corolla 2025'), findsOneWidget);
      expect(find.text('48 000 km'), findsOneWidget);
      expect(find.text('1 overdue'), findsOneWidget);
      expect(find.text('Add another car'), findsOneWidget);
    },
  );

  testWidgets(
    'AT-US02-2: manual entry saves with catalogueId null and shows C7 Reminders limited',
    (tester) async {
      when(
        () => vehiclesRepository.listVehicles(),
      ).thenAnswer((_) async => const Success([]));
      when(
        () => vehiclesRepository.createVehicle(any()),
      ).thenAnswer((_) async => const Success(manualAlmera));

      await sessionCubit.signedIn('tok', firstName: 'Ama');
      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      await tester.tap(find.text('Add a car'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text("My car isn't listed"));
      await tester.tap(find.text("My car isn't listed"));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('manual_make_field')),
        'Nissan',
      );
      await tester.enterText(
        find.byKey(const Key('manual_model_field')),
        'Almera',
      );
      await tester.enterText(
        find.byKey(const Key('manual_year_field')),
        '2016',
      );

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('add_vehicle_odometer_field')),
        '95000',
      );
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Skip for now'));
      await tester.tap(find.text('Skip for now'));
      await tester.pumpAndSettle();

      expect(find.text('Almera 2016 added'), findsOneWidget);
      expect(find.text('Reminders limited'), findsOneWidget);
      expect(
        find.text('No verified schedule, so reminders are limited.'),
        findsOneWidget,
      );

      final captured =
          verify(
                () => vehiclesRepository.createVehicle(captureAny()),
              ).captured.single
              as CreateVehicleInput;
      expect(captured.catalogueId, isNull);
      expect(captured.make, 'Nissan');
      expect(captured.model, 'Almera');
      expect(captured.modelYear, 2016);
      expect(captured.odometerKm, 95000);
    },
  );

  testWidgets(
    'B4 two-car garage opens B5/B6 Car details showing Schedule unknown for V01 (AT-US02-1)',
    (tester) async {
      when(
        () => vehiclesRepository.listVehicles(),
      ).thenAnswer((_) async => const Success([corolla2025, corolla2014]));
      when(
        () => vehiclesRepository.getVehicle(2),
      ).thenAnswer((_) async => const Success(corolla2014));

      await sessionCubit.signedIn('tok', firstName: 'Ama');
      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // B4 Multi-car view
      expect(find.text('Your garage'), findsOneWidget);
      expect(find.text('Toyota Corolla 2025'), findsOneWidget);
      expect(find.text('Toyota Corolla 2014'), findsOneWidget);
      expect(find.text('142 000 km'), findsOneWidget);
      expect(find.text('Schedule unknown'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Toyota Corolla 2014'), 200);
      await tester.tap(find.text('Toyota Corolla 2014'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // B6 Car details, no schedule
      expect(find.text('Car details'), findsOneWidget);
      expect(find.text('Schedule unknown'), findsWidgets);

      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();
      expect(find.text('Catalogue V01'), findsOneWidget);
    },
  );

  testWidgets(
    'Unconfirmed catalogue car explains handbook confirmation on C7 and can be confirmed in Car details',
    (tester) async {
      when(
        () => vehiclesRepository.listVehicles(),
      ).thenAnswer((_) async => const Success([corolla2025Unconfirmed]));
      when(
        () => vehiclesRepository.createVehicle(any()),
      ).thenAnswer((_) async => const Success(corolla2025Unconfirmed));
      when(
        () => vehiclesRepository.getVehicle(4),
      ).thenAnswer((_) async => const Success(corolla2025Unconfirmed));
      when(
        () => vehiclesRepository.updateVehicle(4, any()),
      ).thenAnswer((_) async => const Success(corolla2025));

      await sessionCubit.signedIn('tok', firstName: 'Ama');
      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // Add a catalogue car without ticking the handbook confirmation checkbox
      await tester.scrollUntilVisible(find.text('Add another car'), 200);
      await tester.tap(find.text('Add another car'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('add_vehicle_odometer_field')),
        '48000',
      );
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Skip for now'));
      await tester.tap(find.text('Skip for now'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // C7 explains that confirming the owner's manual turns reminders on
      expect(find.text('Reminders limited'), findsOneWidget);
      expect(
        find.text(
          "Confirm your details match your owner's manual to turn on reminders.",
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Go to garage'));
      await tester.tap(find.text('Go to garage'));
      await tester.pumpAndSettle();

      // Open Car details -> Confirm owner's manual -> Edit sheet -> PATCH handbookConfirmed: true
      await tester.tap(find.text('Toyota Corolla 2025'));
      await tester.pumpAndSettle();

      expect(find.text("Confirm owner's manual"), findsOneWidget);
      await tester.tap(find.text("Confirm owner's manual"));
      await tester.pumpAndSettle();

      final checkbox = find.byKey(
        const Key('edit_handbook_confirmed_checkbox'),
      );
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      final capturedPatch =
          verify(
                () => vehiclesRepository.updateVehicle(4, captureAny()),
              ).captured.single
              as UpdateVehicleInput;
      expect(capturedPatch.handbookConfirmed, isTrue);
      expect(find.text('Schedule supported'), findsOneWidget);
    },
  );

  testWidgets('the garage reads in French with larger text', (tester) async {
    usePhoneSize(tester);
    when(
      () => vehiclesRepository.listVehicles(),
    ).thenAnswer((_) async => const Success([corolla2025]));
    await sessionCubit.signedIn('tok', firstName: 'Ama');
    final router = buildRouter();
    addTearDown(router.dispose);
    final frenchComfort = ComfortCubit(
      InMemoryComfortStorage(
        const ComfortState(language: AppLanguage.french, largerText: true),
      ),
    );
    addTearDown(frenchComfort.close);
    await frenchComfort.load();

    await tester.pumpWidget(
      AutoCareApp(
        router: router,
        sessionCubit: sessionCubit,
        comfortCubit: frenchComfort,
      ),
    );
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    expect(find.text('Bonjour Ama'), findsOneWidget);
    expect(find.text('48 000 km'), findsOneWidget);
    expect(find.text('1 en retard'), findsOneWidget);
    expect(find.text('Garage'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one car is a list row too, and tapping it opens its details', (
    tester,
  ) async {
    usePhoneSize(tester);
    when(
      () => vehiclesRepository.listVehicles(),
    ).thenAnswer((_) async => const Success([corolla2025]));
    when(
      () => vehiclesRepository.getVehicle(corolla2025.id),
    ).thenAnswer((_) async => const Success(corolla2025));
    await sessionCubit.signedIn('tok', firstName: 'Ama');
    final router = buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    expect(find.text('Hi Ama'), findsOneWidget);
    expect(find.byType(VehicleHeroCard), findsNothing);

    await tester.tap(find.text('Toyota Corolla 2025'));
    await tester.pumpAndSettle();

    expect(find.text('Car details'), findsOneWidget);
    expect(find.byType(VehicleHeroCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
