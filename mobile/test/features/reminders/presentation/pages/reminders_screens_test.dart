import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/reminders/domain/entities/reminder_entity.dart';
import 'package:autocare_mobile/features/reminders/domain/repositories/reminders_repository.dart';
import 'package:autocare_mobile/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:autocare_mobile/features/reminders/presentation/pages/reminders_page.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/odometer_reading_entity.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_log_inputs.dart';
import 'package:autocare_mobile/features/service_logs/domain/repositories/service_logs_repository.dart';
import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../helpers/localized_material_app.dart';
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

class _MockRemindersRepo extends Mock implements RemindersRepository {}

class _MockServiceLogsRepo extends Mock implements ServiceLogsRepository {}

void main() {
  late _MockRemindersRepo remindersRepo;
  late _MockServiceLogsRepo serviceLogsRepo;
  late SessionCubit sessionCubit;

  setUpAll(() {
    registerFallbackValue(const CreateOdometerReadingInput(odometerKm: 53400));
  });

  setUp(() async {
    remindersRepo = _MockRemindersRepo();
    serviceLogsRepo = _MockServiceLogsRepo();
    sessionCubit = SessionCubit(_MemoryTokenStorage());
    await sessionCubit.restore();
  });

  tearDown(() async {
    await sessionCubit.close();
  });

  Widget buildDirectRemindersPage({
    required int vehicleId,
    required RemindersRouteArgs args,
    ComfortCubit? comfortCubit,
  }) {
    final cubit = RemindersCubit(
      remindersRepo,
      serviceLogsRepo,
      clock: () => DateTime(2026, 12, 7),
    )..loadReminders(vehicleId, isMinderVehicle: args.isMinderVehicle);

    return AutoCareApp(
      sessionCubit: sessionCubit,
      comfortCubit: comfortCubit,
      router: AppRouter.create(
        sessionCubit: sessionCubit,
        requireAuth: false,
        initialLocation: AppRoutes.vehicleRemindersPath(vehicleId),
        remindersCubitFactory: () => cubit,
      ),
    );
  }

  testWidgets(
    'E1 -> E2/E2w Why is this due? -> E5 Snooze -> E5d snoozed banner & E5x overdue cannot snooze',
    (tester) async {
      final overdueTyres = ReminderEntity(
        ruleId: 'R02',
        serviceKey: 'tyre_rotation',
        label: 'Rotate tyres',
        state: ReminderStateKind.overdue,
        stateLabel: 'Overdue',
        trigger: ReminderTriggerKind.distance,
        intervalKm: 8047,
        lastService: ReminderLastServiceEntity(
          serviceDate: DateTime(2026, 6, 1),
          odometerKm: 40000,
        ),
        currentOdometerKm: 53000,
        explanation: 'Due now by distance: 13 000 km since 1 Jun 2026.',
        sources: const [
          ReminderSourceEntity(
            sourceId: 'S1',
            title: 'Toyota 2025 Corolla maintenance guide',
            url: 'https://example.com',
          ),
        ],
        searchService: 'tyre_service',
      );

      final approachingOil = ReminderEntity(
        ruleId: 'R01',
        serviceKey: 'engine_oil_and_filter',
        label: 'Engine oil and filter',
        state: ReminderStateKind.approaching,
        stateLabel: 'Approaching',
        trigger: ReminderTriggerKind.distance,
        dueDate: DateTime(2027, 6, 1),
        dueOdometerKm: 56093,
        intervalMonths: 12,
        intervalKm: 16093,
        lastService: ReminderLastServiceEntity(
          serviceDate: DateTime(2026, 6, 1),
          odometerKm: 40000,
        ),
        currentOdometerKm: 53000,
        explanation:
            "Toyota says every 16 093 km or 12 months on normal roads.",
        sources: const [
          ReminderSourceEntity(
            sourceId: 'S1',
            title: 'Toyota 2025 Corolla maintenance guide',
            url: 'https://example.com',
          ),
        ],
        searchService: 'oil_service',
      );

      final airFilterNoMechanic = ReminderEntity(
        ruleId: 'R04',
        serviceKey: 'cabin_air_filter',
        label: 'Cabin air filter',
        state: ReminderStateKind.ok,
        stateLabel: 'Up to date',
        trigger: ReminderTriggerKind.notApplicable,
        explanation: 'Up to date.',
        searchService: null, // Must hide "Find a mechanic"!
      );

      when(() => remindersRepo.getVehicleReminders(10)).thenAnswer(
        (_) async => Success(
          VehicleRemindersEntity(
            vehicleId: 10,
            evaluatedOn: DateTime(2026, 12, 7),
            schedule: VehicleScheduleStatus.supported,
            reminders: [overdueTyres, approachingOil, airFilterNoMechanic],
          ),
        ),
      );
      when(
        () => remindersRepo.snoozeReminder(
          vehicleId: 10,
          ruleId: 'R01',
          serviceKey: 'engine_oil_and_filter',
          until: DateTime(2026, 12, 14),
        ),
      ).thenAnswer(
        (_) async => Success(
          ReminderEntity(
            ruleId: 'R01',
            serviceKey: 'engine_oil_and_filter',
            label: 'Engine oil and filter',
            state: ReminderStateKind.approaching,
            stateLabel: 'Approaching',
            trigger: ReminderTriggerKind.distance,
            dueDate: DateTime(2027, 6, 1),
            dueOdometerKm: 56093,
            explanation: approachingOil.explanation,
            sources: approachingOil.sources,
            snoozedUntil: DateTime(2026, 12, 14),
            searchService: 'oil_service',
          ),
        ),
      );

      await tester.pumpWidget(
        buildDirectRemindersPage(
          vehicleId: 10,
          args: const RemindersRouteArgs(vehicleTitle: 'Toyota Corolla 2025'),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // E1: Headline, overdue card with AppStatusChip (!! + Overdue), coming up, folded ok.
      expect(find.text('1 thing needs doing'), findsOneWidget);
      expect(find.text('Rotate tyres'), findsOneWidget);
      expect(find.text('!!'), findsAtLeastNWidgets(1));
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Engine oil and filter'), findsOneWidget);
      expect(find.text('1 is up to date'), findsOneWidget);

      // Tap approaching oil reminder -> E2 Detail
      await tester.tap(find.text('Engine oil and filter'));
      await tester.pumpAndSettle();

      expect(find.text('Why is this due?'), findsOneWidget);
      expect(find.text('Find a mechanic'), findsOneWidget);

      // Expand E2w Why is this due?
      await tester.tap(find.byKey(const Key('why_due_expander')));
      await tester.pumpAndSettle();
      expect(
        find.text('Source: Toyota 2025 Corolla maintenance guide'),
        findsOneWidget,
      );

      // Open E5 Snooze sheet and snooze for 1 week -> E5d banner appears.
      await tester.ensureVisible(
        find.byKey(const Key('reminder_snooze_button')),
      );
      await tester.tap(find.byKey(const Key('reminder_snooze_button')));
      await tester.pumpAndSettle();

      expect(find.text('Snooze this reminder'), findsOneWidget);
      expect(find.text('For 1 week'), findsOneWidget);
      expect(find.text('For 2 weeks'), findsOneWidget);
      expect(find.text('For 1 month'), findsOneWidget);

      await tester.tap(find.text('Snooze').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Snoozed until 14 Dec. Back sooner if overdue.'),
        findsOneWidget,
      );

      // Go back to E1, tap overdue Rotate tyres -> E5x Snooze disabled!
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Why is this due?'));
      await tester.pumpAndSettle();

      final snoozeBtn = tester.widget<TextButton>(
        find.byKey(const Key('reminder_snooze_button')),
      );
      expect(snoozeBtn.onPressed, isNull);
      expect(
        find.textContaining("Overdue reminders can't be snoozed."),
        findsOneWidget,
      );

      // Go back, expand up-to-date air filter -> Find a mechanic MUST be hidden (searchService == null).
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('1 is up to date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cabin air filter').last);
      await tester.pumpAndSettle();

      expect(find.text('Find a mechanic'), findsNothing);
    },
  );

  testWidgets(
    'E3 stale odometer banner opens E6 Update odometer sheet and saves reading',
    (tester) async {
      when(() => remindersRepo.getVehicleReminders(10)).thenAnswer(
        (_) async => Success(
          VehicleRemindersEntity(
            vehicleId: 10,
            evaluatedOn: DateTime(2026, 12, 7),
            schedule: VehicleScheduleStatus.supported,
            reminders: const [
              ReminderEntity(
                ruleId: 'R01',
                serviceKey: 'engine_oil_and_filter',
                label: 'Engine oil and filter',
                state: ReminderStateKind.unknown,
                stateLabel: 'Unknown',
                trigger: ReminderTriggerKind.notApplicable,
                odometerStale: true,
                explanation: 'Update your odometer to calculate distance.',
              ),
            ],
          ),
        ),
      );
      when(() => serviceLogsRepo.saveOdometerReading(10, any())).thenAnswer(
        (_) async => Success(
          SaveOdometerReadingOutcome(
            reading: OdometerReadingEntity(
              id: 8,
              vehicleId: 10,
              odometerKm: 53400,
              readAt: DateTime(2026, 12, 7),
            ),
            savedOffline: false,
          ),
        ),
      );

      await tester.pumpWidget(
        buildDirectRemindersPage(
          vehicleId: 10,
          args: const RemindersRouteArgs(
            vehicleTitle: 'Toyota Corolla 2025',
            latestOdometerKm: 53000,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      // E3 banner + button
      expect(
        find.text('Your odometer reading is over 30 days old.'),
        findsOneWidget,
      );
      // Supported car with unknown rule keeps "Unknown" (not "Schedule unknown")
      expect(find.textContaining('Unknown'), findsOneWidget);
      expect(find.text('Schedule unknown'), findsNothing);

      // Open E6 Update odometer sheet
      await tester.tap(find.text('Update odometer'));
      await tester.pumpAndSettle();

      expect(find.text('Reading today (km)'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('update_odometer_input')),
        '53400',
      );
      await tester.tap(find.text('Save reading'));
      await tester.pumpAndSettle();

      expect(find.text('Odometer saved. Reminders updated.'), findsOneWidget);
    },
  );

  testWidgets(
    'E4 No verified schedule displays Schedule unknown & E7/E8 Honda CR-V reports dashboard code',
    (tester) async {
      // First check E4 (schedule == unknown)
      when(() => remindersRepo.getVehicleReminders(20)).thenAnswer(
        (_) async => Success(
          VehicleRemindersEntity(
            vehicleId: 20,
            evaluatedOn: DateTime(2026, 12, 7),
            schedule: VehicleScheduleStatus.unknown,
            reminders: const [],
          ),
        ),
      );

      await tester.pumpWidget(
        buildDirectRemindersPage(
          vehicleId: 20,
          args: const RemindersRouteArgs(
            vehicleTitle: 'Toyota Corolla 2014',
            isManualVehicle: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Schedule unknown'), findsOneWidget);
      expect(find.text('No verified schedule for this car.'), findsOneWidget);
      expect(find.text('What can I do?'), findsOneWidget);

      // Now check E7 + E8 (Honda CR-V Maintenance Minder)
      when(() => remindersRepo.getVehicleReminders(30)).thenAnswer(
        (_) async => Success(
          VehicleRemindersEntity(
            vehicleId: 30,
            evaluatedOn: DateTime(2026, 12, 7),
            schedule: VehicleScheduleStatus.supported,
            reminders: const [
              ReminderEntity(
                ruleId: 'R11',
                serviceKey: 'brake_fluid',
                label: 'Replace brake fluid',
                state: ReminderStateKind.overdue,
                stateLabel: 'Overdue',
                trigger: ReminderTriggerKind.dashboard,
                explanation: 'Due now based on dashboard code 7.',
                searchService: 'brake_service',
              ),
            ],
          ),
        ),
      );
      when(
        () => remindersRepo.listMinderPrompts(30),
      ).thenAnswer((_) async => const Success<List<MinderPromptEntity>>([]));
      when(
        () => remindersRepo.reportMinderPrompt(vehicleId: 30, code: '7'),
      ).thenAnswer(
        (_) async => Success(
          MinderPromptEntity(
            id: 9,
            code: '7',
            reportedAt: DateTime.utc(2026, 12, 7),
          ),
        ),
      );

      final crvCubit = RemindersCubit(
        remindersRepo,
        serviceLogsRepo,
        clock: () => DateTime(2026, 12, 7),
      )..loadReminders(30, isMinderVehicle: true);

      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider<RemindersCubit>.value(
            value: crvCubit,
            child: const RemindersPage(
              vehicleId: 30,
              args: RemindersRouteArgs(
                vehicleTitle: 'Honda CR-V 2025',
                isMinderVehicle: true,
                latestOdometerKm: 31200,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your dashboard comes first'), findsOneWidget);
      expect(find.text('Report a dashboard code'), findsOneWidget);

      await tester.tap(find.text('Report a dashboard code'));
      await tester.pumpAndSettle();

      expect(find.text('Which code is on your dashboard?'), findsOneWidget);
      expect(find.text('Code 7'), findsOneWidget);
      expect(find.text('Code A'), findsOneWidget);
      expect(find.text('Another code'), findsOneWidget);

      when(() => remindersRepo.listMinderPrompts(30)).thenAnswer(
        (_) async => Success([
          MinderPromptEntity(
            id: 9,
            code: '7',
            reportedAt: DateTime.utc(2026, 12, 7),
          ),
        ]),
      );

      await tester.tap(find.text('Report code 7'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard code 7 reported.'), findsOneWidget);
      expect(find.text('Code 7'), findsOneWidget);
      await crvCubit.close();
    },
  );

  testWidgets('the reminders list reads in French with larger text', (
    tester,
  ) async {
    usePhoneSize(tester);
    final overdue = ReminderEntity(
      ruleId: 'R02',
      serviceKey: 'tyre_rotation',
      label: 'Rotate tyres',
      state: ReminderStateKind.overdue,
      stateLabel: 'Overdue',
      trigger: ReminderTriggerKind.distance,
      explanation: 'Due now by distance.',
    );
    final approaching = ReminderEntity(
      ruleId: 'R01',
      serviceKey: 'engine_oil_and_filter',
      label: 'Engine oil and filter',
      state: ReminderStateKind.approaching,
      stateLabel: 'Approaching',
      trigger: ReminderTriggerKind.time,
      dueDate: DateTime(2027, 6, 1),
      explanation: '',
    );
    when(() => remindersRepo.getVehicleReminders(10)).thenAnswer(
      (_) async => Success(
        VehicleRemindersEntity(
          vehicleId: 10,
          evaluatedOn: DateTime(2026, 12, 7),
          schedule: VehicleScheduleStatus.supported,
          reminders: [overdue, approaching],
        ),
      ),
    );
    final frenchComfort = ComfortCubit(
      InMemoryComfortStorage(
        const ComfortState(language: AppLanguage.french, largerText: true),
      ),
    );
    addTearDown(frenchComfort.close);
    await frenchComfort.load();

    await tester.pumpWidget(
      buildDirectRemindersPage(
        vehicleId: 10,
        args: const RemindersRouteArgs(vehicleTitle: 'Toyota Corolla 2025'),
        comfortCubit: frenchComfort,
      ),
    );
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    expect(find.text('1 chose à faire'), findsOneWidget);
    expect(find.text('Permutation des pneus'), findsOneWidget);
    expect(find.text('Huile moteur et filtre'), findsOneWidget);
    expect(
      find.text('Bientôt dû · à faire avant le 1 juin 2027'),
      findsOneWidget,
    );
    expect(find.text('Rotate tyres'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
