import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/network_info.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/core/sync/local_sync_database.dart';
import 'package:autocare_mobile/core/sync/sync_cubit.dart';
import 'package:autocare_mobile/core/sync/sync_queue_service.dart';
import 'package:autocare_mobile/core/sync/sync_status.dart';
import 'package:autocare_mobile/features/service_logs/data/datasources/service_logs_remote_datasource.dart';
import 'package:autocare_mobile/features/service_logs/data/models/service_log_dto.dart';
import 'package:autocare_mobile/features/service_logs/data/repositories/service_logs_repository_impl.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_key.dart';
import 'package:autocare_mobile/features/service_logs/presentation/bloc/log_service_bloc.dart';
import 'package:autocare_mobile/features/service_logs/presentation/cubit/service_history_cubit.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_entity.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_enums.dart';
import 'package:autocare_mobile/features/vehicles/domain/entities/vehicle_reminder_summary.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/garage_cubit.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/vehicle_detail_cubit.dart';
import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../helpers/phone_size.dart';
import '../../../../helpers/a11y.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? _token = 'test-token';
  @override
  Future<void> clearToken() async => _token = null;
  @override
  Future<String?> readToken() async => _token;
  @override
  Future<void> saveToken(String token) async => _token = token;
}

class _MockVehiclesRepository extends Mock implements VehiclesRepository {}

class _MockServiceLogsRemote extends Mock
    implements ServiceLogsRemoteDataSource {}

class _MutableNetworkInfo implements NetworkInfo {
  _MutableNetworkInfo({this.connected = true});
  bool connected;

  @override
  Future<bool> get isConnected async => connected;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

final _corolla = VehicleEntity(
  id: 10,
  catalogueId: 'V01',
  make: 'Toyota',
  model: 'Corolla',
  modelYear: 2025,
  powertrain: Powertrain.petrol,
  bodyStyle: BodyStyle.sedan,
  sourceMarket: SourceMarket.us,
  drivingCondition: DrivingCondition.normal,
  handbookConfirmed: true,
  reminderSupport: ReminderSupport.supported,
  latestOdometerKm: 53000,
  latestOdometerAt: DateTime(2026, 11, 21),
);

void main() {
  late _MockVehiclesRepository vehiclesRepo;
  late _MockServiceLogsRemote remote;
  late InMemoryLocalSyncStore store;
  late _MutableNetworkInfo network;
  late SyncQueueService syncQueue;
  late SyncCubit syncCubit;
  late ServiceLogsRepositoryImpl serviceLogsRepo;
  late SessionCubit sessionCubit;

  setUp(() async {
    vehiclesRepo = _MockVehiclesRepository();
    remote = _MockServiceLogsRemote();
    store = InMemoryLocalSyncStore();
    network = _MutableNetworkInfo(connected: true);
    syncQueue = SyncQueueService(
      store: store,
      networkInfo: network,
      startConnectivityListener: false,
    );
    syncCubit = SyncCubit(syncQueue);
    serviceLogsRepo = ServiceLogsRepositoryImpl(
      remote: remote,
      localStore: store,
      syncQueue: syncQueue,
      networkInfo: network,
    );
    sessionCubit = SessionCubit(_MemoryTokenStorage());
    await sessionCubit.restore();

    when(
      () => vehiclesRepo.listVehicles(),
    ).thenAnswer((_) async => Success([_corolla]));
    when(
      () => vehiclesRepo.getVehicle(10),
    ).thenAnswer((_) async => Success(_corolla));
    when(() => vehiclesRepo.listVehicleReminders(10)).thenAnswer(
      (_) async => const Success<List<VehicleReminderItemEntity>>([]),
    );
    when(() => remote.listServiceLogs(10)).thenAnswer((_) async => []);
  });

  tearDown(() async {
    await syncCubit.close();
    await syncQueue.dispose();
    await sessionCubit.close();
  });

  Widget buildApp({ComfortCubit? comfortCubit}) {
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      initialLocation: '/vehicles/10',
      garageCubitFactory: () => GarageCubit(vehiclesRepo),
      vehicleDetailCubitFactory: () => VehicleDetailCubit(vehiclesRepo),
      logServiceBlocFactory: () => LogServiceBloc(serviceLogsRepo),
      serviceHistoryCubitFactory: () =>
          ServiceHistoryCubit(serviceLogsRepo, syncQueue),
    );
    return AutoCareApp(
      router: router,
      sessionCubit: sessionCubit,
      syncCubit: syncCubit,
      comfortCubit: comfortCubit,
    );
  }

  testWidgets(
    'online Log a Service wizard completes D1 -> D2 -> D3c lower confirm -> D4 oil spec -> D6 Service logged',
    (tester) async {
      when(() => remote.createServiceLog(10, any())).thenAnswer(
        (_) async => [
          ServiceLogDto(
            id: 42,
            vehicleId: 10,
            serviceKey: ServiceKey.engineOilAndFilter,
            serviceDate: DateTime(2026, 12, 7),
            odometerKm: 45000,
            confirmed: true,
            oilMeetsSpec: true,
            createdAt: DateTime.utc(2026, 12, 7, 10),
          ),
        ],
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // Tap "Log a service" on Car details.
      await tester.ensureVisible(find.text('Log a service'));
      await tester.tap(find.text('Log a service'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // D1: What was done?
      expect(find.text('What was done?'), findsOneWidget);
      await tester.tap(find.text('Oil and filter'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // D2: When was it done?
      expect(find.text('When was it done?'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // D3 -> D3c: Enter lower reading 45 000 km and confirm.
      expect(find.text('What did the odometer say?'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('service_odometer_input')),
        '45000',
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('45 000 km is lower than 53 000 km'), findsOneWidget);
      expect(find.text('Change the reading'), findsOneWidget);
      await tester.tap(find.text('Yes, 45 000 km is right'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // D4: One last question (oil grade) + Save service.
      expect(find.text('One last question'), findsOneWidget);
      expect(
        find.text("Was the oil the grade in your owner's manual?"),
        findsOneWidget,
      );
      expect(find.text('Yes'), findsOneWidget);
      expect(find.text('No'), findsOneWidget);
      expect(find.text('Not sure'), findsOneWidget);

      await tester.ensureVisible(find.text('Save service'));
      await tester.tap(find.text('Save service'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // D6: Service logged completion screen.
      expect(find.text('Service logged'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Returns to Car details with D5 confirmation snackbar.
      expect(
        find.text('Service saved. Engine oil is up to date.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'offline save shows G8 snackbar and displays pending row in History tab',
    (tester) async {
      network.connected = false;
      when(
        () => remote.listServiceLogs(10),
      ).thenThrow(const NetworkException('Offline'));

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      await tester.ensureVisible(find.text('Log a service'));
      await tester.tap(find.text('Log a service'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tyre rotation'));
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Skip, I don't know"));
      await tester.pumpAndSettle();

      expect(find.text('Check and save'), findsOneWidget);
      await tester.ensureVisible(find.text('Save service'));
      await tester.tap(find.text('Save service'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // G8 snackbar appears immediately on return to Car details.
      expect(
        find.text("Saved on your phone. It'll sync when you're back online."),
        findsOneWidget,
      );

      // Switch to History tab -> pending tyre rotation is visible.
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Tyre rotation'), findsOneWidget);
      expect(find.textContaining('Waiting to sync'), findsOneWidget);
    },
  );

  testWidgets(
    'background 409 conflict surfaces Needs attention card in History and resolves on tap',
    (tester) async {
      // Queue an item offline, then reconnect where first sync gets 409 and confirm succeeds.
      await syncQueue.enqueue(
        vehicleId: 10,
        operationType: SyncOperationType.serviceLog,
        payload: {
          'service_keys': ['engine_oil_and_filter'],
          'service_date': '2026-11-27',
          'odometer_km': 45000,
          'confirm_lower': false,
        },
      );

      when(() => remote.createServiceLog(10, any())).thenAnswer((inv) async {
        final payload = inv.positionalArguments[1] as Map<String, dynamic>;
        if (payload['confirm_lower'] != true) {
          throw const ApiException(
            statusCode: 409,
            code: 'odometer_lower_than_latest',
            message:
                'This mileage is lower than the previous reading. Is it correct?',
            details: {'latest_odometer_km': 53000},
          );
        }
        return [
          ServiceLogDto(
            id: 77,
            vehicleId: 10,
            serviceKey: ServiceKey.engineOilAndFilter,
            serviceDate: DateTime(2026, 11, 27),
            odometerKm: 45000,
            confirmed: true,
            createdAt: DateTime.utc(2026, 11, 27),
          ),
        ];
      });

      await syncQueue.syncNow(ignoreBackoff: true);
      expect(syncQueue.currentSnapshot.needsAttentionCount, 1);

      when(() => remote.listServiceLogs(10)).thenAnswer((_) async => []);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(
        find.text('Needs attention · Engine oil and filter'),
        findsOneWidget,
      );
      expect(find.text('Yes, 45 000 km is right'), findsOneWidget);

      // Update mock for post-confirm reload.
      when(() => remote.listServiceLogs(10)).thenAnswer(
        (_) async => [
          ServiceLogDto(
            id: 77,
            vehicleId: 10,
            serviceKey: ServiceKey.engineOilAndFilter,
            serviceDate: DateTime(2026, 11, 27),
            odometerKm: 45000,
            confirmed: true,
            createdAt: DateTime.utc(2026, 11, 27),
          ),
        ],
      );

      await tester.tap(find.text('Yes, 45 000 km is right'));
      await tester.pumpAndSettle();

      expect(syncQueue.currentSnapshot.needsAttentionCount, 0);
      expect(
        find.text('Needs attention · Engine oil and filter'),
        findsNothing,
      );
      expect(find.text('Engine oil and filter'), findsOneWidget);
    },
  );

  testWidgets('the service log wizard reads in French with larger text', (
    tester,
  ) async {
    usePhoneSize(tester);
    final frenchComfort = ComfortCubit(
      InMemoryComfortStorage(
        const ComfortState(language: AppLanguage.french, largerText: true),
      ),
    );
    addTearDown(frenchComfort.close);
    await frenchComfort.load();

    await tester.pumpWidget(buildApp(comfortCubit: frenchComfort));
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    await tester.ensureVisible(find.text('Enregistrer un entretien').first);
    await tester.tap(find.text('Enregistrer un entretien').first);
    await tester.pumpAndSettle();

    expect(find.text("Qu'est-ce qui a été fait\u00a0?"), findsOneWidget);
    expect(find.text('Permutation des pneus'), findsOneWidget);
    expect(find.text('Étape 1 sur 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
