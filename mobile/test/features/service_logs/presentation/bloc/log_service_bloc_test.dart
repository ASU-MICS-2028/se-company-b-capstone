import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_key.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_log_entity.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_log_inputs.dart';
import 'package:autocare_mobile/features/service_logs/domain/repositories/service_logs_repository.dart';
import 'package:autocare_mobile/features/service_logs/presentation/bloc/log_service_bloc.dart';
import 'package:autocare_mobile/features/service_logs/presentation/bloc/log_service_event.dart';
import 'package:autocare_mobile/features/service_logs/presentation/bloc/log_service_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ServiceLogsRepository {}

void main() {
  late _MockRepo repo;
  final fixedNow = DateTime(2026, 12, 7);

  setUpAll(() {
    registerFallbackValue(
      CreateServiceLogInput(
        serviceKeys: const [ServiceKey.engineOilAndFilter],
        serviceDate: DateTime(2026, 12, 7),
      ),
    );
  });

  setUp(() {
    repo = _MockRepo();
  });

  LogServiceBloc buildBloc() => LogServiceBloc(repo, clock: () => fixedNow);

  blocTest<LogServiceBloc, LogServiceState>(
    'blocks future dates on Step 2 (AT-US04-3, D2e)',
    build: buildBloc,
    act: (bloc) {
      bloc
        ..add(
          const LogServiceInitialized(
            vehicleId: 1,
            vehicleTitle: 'Toyota Corolla 2025',
            latestOdometerKm: 53000,
          ),
        )
        ..add(const LogServiceKeyToggled(ServiceKey.engineOilAndFilter))
        ..add(const LogServiceStep1Submitted())
        ..add(LogServiceDateChanged(DateTime(2026, 12, 9)))
        ..add(const LogServiceStep2Submitted());
    },
    verify: (bloc) {
      expect(bloc.state.step, 2);
      expect(bloc.state.dateError, "The date can't be in the future.");
    },
  );

  blocTest<LogServiceBloc, LogServiceState>(
    'prompts D3c confirmation on lower mileage and submits confirm_lower: true + oil_meets_spec',
    build: () {
      when(() => repo.saveServiceLog(1, any())).thenAnswer(
        (_) async => Success(
          SaveServiceLogOutcome(
            logs: [
              ServiceLogEntity(
                id: 5,
                vehicleId: 1,
                serviceKey: ServiceKey.engineOilAndFilter,
                serviceDate: DateTime(2026, 12, 7),
                odometerKm: 45000,
                confirmed: true,
                oilMeetsSpec: false,
                createdAt: fixedNow,
              ),
            ],
          ),
        ),
      );
      return buildBloc();
    },
    act: (bloc) async {
      bloc
        ..add(
          LogServiceInitialized(
            vehicleId: 1,
            vehicleTitle: 'Toyota Corolla 2025',
            latestOdometerKm: 53000,
            latestOdometerDate: DateTime(2026, 11, 21),
          ),
        )
        ..add(const LogServiceKeyToggled(ServiceKey.engineOilAndFilter))
        ..add(const LogServiceStep1Submitted())
        ..add(const LogServiceStep2Submitted())
        ..add(const LogServiceOdometerChanged('45 000'))
        ..add(const LogServiceStep3Submitted());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.step, 3);
      expect(
        bloc.state.pendingConfirmationReason,
        OdometerConfirmationReason.lowerThanLatest,
      );
      bloc
        ..add(const LogServiceOdometerConfirmed())
        ..add(const LogServiceOilSpecChanged(OilSpecAnswer.no))
        ..add(const LogServiceSubmitted());
    },
    verify: (bloc) {
      expect(bloc.state.status, LogServiceStatus.savedOnline);
      final captured =
          verify(() => repo.saveServiceLog(1, captureAny())).captured.single
              as CreateServiceLogInput;
      expect(captured.confirmLower, isTrue);
      expect(captured.oilMeetsSpec, isFalse);
      expect(captured.odometerKm, 45000);
    },
  );

  blocTest<LogServiceBloc, LogServiceState>(
    'backdated service at lower mileage advances straight to Step 4 without prompt (D-006)',
    build: buildBloc,
    act: (bloc) {
      bloc
        ..add(
          LogServiceInitialized(
            vehicleId: 1,
            vehicleTitle: 'Toyota Corolla 2025',
            latestOdometerKm: 48000,
            latestOdometerDate: DateTime(2026, 11, 21),
          ),
        )
        ..add(const LogServiceKeyToggled(ServiceKey.tyreRotation))
        ..add(const LogServiceStep1Submitted())
        ..add(LogServiceDateChanged(DateTime(2026, 6, 1)))
        ..add(const LogServiceStep2Submitted())
        ..add(const LogServiceOdometerChanged('40 000'))
        ..add(const LogServiceStep3Submitted());
    },
    verify: (bloc) {
      expect(bloc.state.step, 4);
      expect(bloc.state.needsConfirmation, isFalse);
      expect(bloc.state.parsedOdometerKm, 40000);
    },
  );

  blocTest<LogServiceBloc, LogServiceState>(
    'emits savedOffline when repository queues record offline (ADR-007, G8)',
    build: () {
      when(() => repo.saveServiceLog(1, any())).thenAnswer(
        (_) async => Success(
          SaveServiceLogOutcome(
            savedOffline: true,
            logs: [
              ServiceLogEntity(
                clientId: 'service_log_1',
                vehicleId: 1,
                serviceKey: ServiceKey.engineOilAndFilter,
                serviceDate: fixedNow,
                createdAt: fixedNow,
              ),
            ],
          ),
        ),
      );
      return buildBloc();
    },
    act: (bloc) {
      bloc
        ..add(
          const LogServiceInitialized(
            vehicleId: 1,
            vehicleTitle: 'Toyota Corolla 2025',
          ),
        )
        ..add(const LogServiceKeyToggled(ServiceKey.engineOilAndFilter))
        ..add(const LogServiceStep1Submitted())
        ..add(const LogServiceStep2Submitted())
        ..add(const LogServiceOdometerSkipped())
        ..add(const LogServiceOilSpecChanged(OilSpecAnswer.notSure))
        ..add(const LogServiceSubmitted());
    },
    verify: (bloc) {
      expect(bloc.state.status, LogServiceStatus.savedOffline);
      final captured =
          verify(() => repo.saveServiceLog(1, captureAny())).captured.single
              as CreateServiceLogInput;
      expect(captured.odometerKm, isNull);
      expect(captured.oilMeetsSpec, isNull);
    },
  );
}
