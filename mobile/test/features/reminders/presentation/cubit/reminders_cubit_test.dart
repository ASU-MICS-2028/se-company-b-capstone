import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/reminders/domain/entities/reminder_entity.dart';
import 'package:autocare_mobile/features/reminders/domain/repositories/reminders_repository.dart';
import 'package:autocare_mobile/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:autocare_mobile/features/reminders/presentation/cubit/reminders_state.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/odometer_reading_entity.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_log_inputs.dart';
import 'package:autocare_mobile/features/service_logs/domain/repositories/service_logs_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemindersRepo extends Mock implements RemindersRepository {}

class _MockServiceLogsRepo extends Mock implements ServiceLogsRepository {}

void main() {
  late _MockRemindersRepo remindersRepo;
  late _MockServiceLogsRepo serviceLogsRepo;
  final fixedNow = DateTime(2026, 12, 7);

  setUpAll(() {
    registerFallbackValue(const CreateOdometerReadingInput(odometerKm: 50000));
  });

  setUp(() {
    remindersRepo = _MockRemindersRepo();
    serviceLogsRepo = _MockServiceLogsRepo();
  });

  RemindersCubit buildCubit() =>
      RemindersCubit(remindersRepo, serviceLogsRepo, clock: () => fixedNow);

  final overdueTyres = ReminderEntity(
    ruleId: 'R02',
    serviceKey: 'tyre_rotation',
    label: 'Rotate tyres',
    state: ReminderStateKind.overdue,
    stateLabel: 'Overdue',
    trigger: ReminderTriggerKind.distance,
    explanation: 'Due now by distance.',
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
    explanation: "Toyota says every 16 093 km or 12 months on normal roads.",
    sources: const [
      ReminderSourceEntity(
        sourceId: 'S1',
        title: 'Toyota 2025 Corolla maintenance guide',
        url: 'https://example.com',
      ),
    ],
    searchService: 'oil_service',
  );

  test('loads reminders and minder prompts for Honda vehicles', () async {
    when(() => remindersRepo.getVehicleReminders(5)).thenAnswer(
      (_) async => Success(
        VehicleRemindersEntity(
          vehicleId: 5,
          evaluatedOn: fixedNow,
          schedule: VehicleScheduleStatus.supported,
          reminders: [approachingOil],
        ),
      ),
    );
    when(() => remindersRepo.listMinderPrompts(5)).thenAnswer(
      (_) async => Success([
        MinderPromptEntity(
          id: 1,
          code: '7',
          reportedAt: DateTime.utc(2026, 12, 7),
        ),
      ]),
    );

    final cubit = buildCubit();
    await cubit.loadReminders(5, isMinderVehicle: true);

    expect(cubit.state.status, RemindersStatus.loaded);
    expect(cubit.state.reminders, [approachingOil]);
    expect(cubit.state.activeMinderPrompts.single.code, '7');
    await cubit.close();
  });

  test('refuses snooze on Overdue reminders (D-005)', () async {
    final cubit = buildCubit();
    final res = await cubit.snoozeReminder(
      overdueTyres,
      DateTime(2026, 12, 14),
    );

    expect(res, isA<Err<ReminderEntity>>());
    expect((res as Err<ReminderEntity>).failure.code, 'cannot_snooze_overdue');
    verifyNever(
      () => remindersRepo.snoozeReminder(
        vehicleId: any(named: 'vehicleId'),
        ruleId: any(named: 'ruleId'),
        serviceKey: any(named: 'serviceKey'),
        until: any(named: 'until'),
      ),
    );
    await cubit.close();
  });

  test('caps snooze at 30 days (D-005)', () async {
    final cubit = buildCubit();
    final res = await cubit.snoozeReminder(
      approachingOil,
      DateTime(2027, 1, 7), // 31 days later
    );

    expect(res, isA<Err<ReminderEntity>>());
    final err = res as Err<ReminderEntity>;
    expect(err.failure, isA<ValidationFailure>());
    expect(err.failure.code, 'snooze_too_long');
    await cubit.close();
  });

  test(
    'snoozes approaching reminder for 7 days and reloads reminders',
    () async {
      final targetDate = DateTime(2026, 12, 14);
      final snoozed = ReminderEntity(
        ruleId: 'R01',
        serviceKey: 'engine_oil_and_filter',
        label: 'Engine oil and filter',
        state: ReminderStateKind.approaching,
        stateLabel: 'Approaching',
        trigger: ReminderTriggerKind.distance,
        explanation: approachingOil.explanation,
        snoozedUntil: targetDate,
      );

      when(() => remindersRepo.getVehicleReminders(10)).thenAnswer(
        (_) async => Success(
          VehicleRemindersEntity(
            vehicleId: 10,
            evaluatedOn: fixedNow,
            schedule: VehicleScheduleStatus.supported,
            reminders: [snoozed],
          ),
        ),
      );
      when(
        () => remindersRepo.snoozeReminder(
          vehicleId: 10,
          ruleId: 'R01',
          serviceKey: 'engine_oil_and_filter',
          until: targetDate,
        ),
      ).thenAnswer((_) async => Success(snoozed));

      final cubit = buildCubit();
      await cubit.loadReminders(10);
      final res = await cubit.snoozeReminder(approachingOil, targetDate);

      expect(res, isA<Success<ReminderEntity>>());
      expect(cubit.state.reminders.single.snoozedUntil, targetDate);
      await cubit.close();
    },
  );

  test(
    'updateOdometer saves via ServiceLogsRepository and refreshes reminders',
    () async {
      when(() => remindersRepo.getVehicleReminders(10)).thenAnswer(
        (_) async => Success(
          VehicleRemindersEntity(
            vehicleId: 10,
            evaluatedOn: fixedNow,
            schedule: VehicleScheduleStatus.supported,
            reminders: [approachingOil],
          ),
        ),
      );
      when(() => serviceLogsRepo.saveOdometerReading(10, any())).thenAnswer(
        (_) async => Success(
          SaveOdometerReadingOutcome(
            reading: OdometerReadingEntity(
              id: 5,
              vehicleId: 10,
              odometerKm: 53400,
              readAt: fixedNow,
            ),
            savedOffline: false,
          ),
        ),
      );

      final cubit = buildCubit();
      await cubit.loadReminders(10);
      final res = await cubit.updateOdometer(odometerKm: 53400);

      expect(res, isA<Success<SaveOdometerReadingOutcome>>());
      verify(() => remindersRepo.getVehicleReminders(10)).called(2);
      await cubit.close();
    },
  );

  test('reportMinderCode and clearMinderPrompt reload reminders', () async {
    final prompt = MinderPromptEntity(
      id: 3,
      code: '7',
      reportedAt: DateTime.utc(2026, 12, 7),
    );
    when(() => remindersRepo.getVehicleReminders(5)).thenAnswer(
      (_) async => Success(
        VehicleRemindersEntity(
          vehicleId: 5,
          evaluatedOn: fixedNow,
          schedule: VehicleScheduleStatus.supported,
          reminders: [overdueTyres],
        ),
      ),
    );
    when(
      () => remindersRepo.listMinderPrompts(5),
    ).thenAnswer((_) async => Success([prompt]));
    when(
      () => remindersRepo.reportMinderPrompt(vehicleId: 5, code: '7'),
    ).thenAnswer((_) async => Success(prompt));
    when(
      () => remindersRepo.clearMinderPrompt(vehicleId: 5, promptId: 3),
    ).thenAnswer(
      (_) async => Success(
        MinderPromptEntity(
          id: 3,
          code: '7',
          reportedAt: prompt.reportedAt,
          clearedAt: DateTime.utc(2026, 12, 7, 12),
        ),
      ),
    );

    final cubit = buildCubit();
    await cubit.loadReminders(5, isMinderVehicle: true);

    expect(
      await cubit.reportMinderCode('7'),
      isA<Success<MinderPromptEntity>>(),
    );
    expect(
      await cubit.clearMinderPrompt(3),
      isA<Success<MinderPromptEntity>>(),
    );
    verify(() => remindersRepo.getVehicleReminders(5)).called(3);
    await cubit.close();
  });

  test('refuses a snooze date that is not in the future', () async {
    final cubit = buildCubit();
    final res = await cubit.snoozeReminder(
      approachingOil,
      DateTime(2026, 12, 7),
    );
    expect((res as Err<ReminderEntity>).failure.code, 'snooze_date_in_past');
    await cubit.close();
  });

  test('refuses an empty dashboard code', () async {
    final cubit = buildCubit();
    final res = await cubit.reportMinderCode('  ');
    expect(
      (res as Err<MinderPromptEntity>).failure.code,
      'missing_dashboard_code',
    );
    await cubit.close();
  });
}
