import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/job_request.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/job_requests_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/requests_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/requests_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRepository extends Mock implements JobRequestsRepository {}

void main() {
  late _MockRepository repo;
  late RequestsCubit cubit;

  final pending = jobRequest(id: 12);
  final older = jobRequest(id: 10, title: 'Flat tyre');
  final accepted = jobRequest(
    id: 11,
    status: RequestStatus.accepted,
    driver: const RequestDriver(name: 'Ama'),
  );

  setUpAll(() => registerFallbackValue(DeclineReason.busy));

  setUp(() {
    repo = _MockRepository();
    cubit = RequestsCubit(repo);
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => Success([pending, accepted, older]));
  });

  tearDown(() => cubit.close());

  test(
    'loads and splits requests into NEW and ACCEPTED, newest first',
    () async {
      await cubit.load();
      expect(cubit.state.status, RequestsStatus.loaded);
      expect(cubit.state.pending.map((r) => r.id), [12, 10]);
      expect(cubit.state.accepted.map((r) => r.id), [11]);
      expect(cubit.state.isEmpty, isFalse);
    },
  );

  test(
    'accepted requests start with details open, so the driver shows (M5)',
    () async {
      await cubit.load();
      expect(cubit.state.expanded, {11});
    },
  );

  test('an empty list is the M7 empty state', () async {
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => const Success(<JobRequest>[]));
    await cubit.load();
    expect(cubit.state.isEmpty, isTrue);
  });

  test('a failed first load shows the failure', () async {
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => const Err(NetworkFailure()));
    await cubit.load();
    expect(cubit.state.status, RequestsStatus.failure);
    expect(cubit.state.loadFailure, isA<NetworkFailure>());
  });

  test('a failed refresh keeps the list on screen', () async {
    await cubit.load();
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => const Err(NetworkFailure()));
    await cubit.refresh();
    expect(cubit.state.status, RequestsStatus.loaded);
    expect(cubit.state.requests, hasLength(3));
    expect(cubit.state.notice?.kind, RequestsNoticeKind.error);
  });

  group('new requests while the app is open', () {
    final fresh = jobRequest(id: 13, title: 'Brakes squeal');

    test('the first load announces nothing', () async {
      await cubit.load();
      expect(cubit.state.arrival, isNull);
    });

    test('a refresh announces a pending request it had not seen', () async {
      await cubit.load();
      when(
        () => repo.getRequests(),
      ).thenAnswer((_) async => Success([fresh, pending, accepted, older]));
      await cubit.refresh(quiet: true);
      expect(cubit.state.arrival?.request, fresh);

      final first = cubit.state.arrival;
      await cubit.refresh(quiet: true);
      expect(cubit.state.arrival, first, reason: 'announced once');
    });

    test('a quiet refresh that fails says nothing', () async {
      await cubit.load();
      when(
        () => repo.getRequests(),
      ).thenAnswer((_) async => const Err(NetworkFailure()));
      await cubit.refresh(quiet: true);
      expect(cubit.state.notice, isNull);
      expect(cubit.state.requests, hasLength(3));
    });
  });

  test('toggles details for one card', () async {
    await cubit.load();
    cubit.toggleDetails(12);
    expect(cubit.state.expanded, {11, 12});
    cubit.toggleDetails(12);
    expect(cubit.state.expanded, {11});
  });

  test(
    'accepting moves the request to ACCEPTED, opens it and names the driver',
    () async {
      await cubit.load();
      final done = jobRequest(
        id: 12,
        status: RequestStatus.accepted,
        driver: const RequestDriver(name: 'Kwame'),
      );
      when(() => repo.accept(12)).thenAnswer((_) async => Success(done));

      final future = cubit.accept(12);
      expect(cubit.state.busyId, 12);
      await future;

      expect(cubit.state.busyId, isNull);
      expect(cubit.state.pending.map((r) => r.id), [10]);
      expect(cubit.state.accepted.map((r) => r.id), [12, 11]);
      expect(cubit.state.expanded, contains(12));
      expect(cubit.state.notice?.kind, RequestsNoticeKind.accepted);
      expect(cubit.state.notice?.driverName, 'Kwame');
    },
  );

  test('declining removes the request', () async {
    await cubit.load();
    when(() => repo.decline(12, DeclineReason.busy)).thenAnswer(
      (_) async => Success(jobRequest(id: 12, status: RequestStatus.declined)),
    );
    await cubit.decline(12, DeclineReason.busy);
    expect(cubit.state.requests.map((r) => r.id), [11, 10]);
    expect(cubit.state.notice?.kind, RequestsNoticeKind.declined);
  });

  test('a request already handled elsewhere says so and reloads', () async {
    await cubit.load();
    when(() => repo.accept(12)).thenAnswer(
      (_) async => const Err(
        ServerFailure('closed', code: 'request_closed', statusCode: 409),
      ),
    );
    when(() => repo.getRequests()).thenAnswer((_) async => Success([accepted]));
    await cubit.accept(12);
    expect(cubit.state.notice?.kind, RequestsNoticeKind.closed);
    expect(cubit.state.requests.map((r) => r.id), [11]);
    expect(cubit.state.busyId, isNull);
  });

  test('a request the driver cancelled says so and reloads', () async {
    await cubit.load();
    when(() => repo.accept(12)).thenAnswer(
      (_) async => const Err(
        ServerFailure('gone', code: 'request_cancelled', statusCode: 409),
      ),
    );
    when(() => repo.getRequests()).thenAnswer((_) async => Success([accepted]));
    await cubit.accept(12);
    expect(cubit.state.notice?.kind, RequestsNoticeKind.cancelled);
    expect(cubit.state.requests.map((r) => r.id), [11]);
  });

  test('a paused listing says so and reloads', () async {
    await cubit.load();
    when(() => repo.accept(12)).thenAnswer(
      (_) async => const Err(
        ServerFailure('paused', code: 'listing_paused', statusCode: 409),
      ),
    );
    await cubit.accept(12);
    expect(cubit.state.notice?.kind, RequestsNoticeKind.paused);
    verify(() => repo.getRequests()).called(2);
  });

  test('another failure keeps the card and reports the error', () async {
    await cubit.load();
    when(
      () => repo.decline(12, null),
    ).thenAnswer((_) async => const Err(NetworkFailure()));
    await cubit.decline(12, null);
    expect(cubit.state.requests, hasLength(3));
    expect(cubit.state.notice?.kind, RequestsNoticeKind.error);
    expect(cubit.state.notice?.failure, isA<NetworkFailure>());
    expect(cubit.state.busyId, isNull);
  });

  test('ignores a second action while one is running', () async {
    await cubit.load();
    when(() => repo.accept(any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return Success(jobRequest(id: 12, status: RequestStatus.accepted));
    });
    final first = cubit.accept(12);
    await cubit.accept(10);
    await first;
    verify(() => repo.accept(12)).called(1);
    verifyNever(() => repo.accept(10));
  });

  test('each notice is new, even when the same thing happens twice', () async {
    await cubit.load();
    when(
      () => repo.decline(any(), any()),
    ).thenAnswer((_) async => const Err(NetworkFailure()));
    await cubit.decline(12, null);
    final first = cubit.state.notice;
    await cubit.decline(12, null);
    expect(cubit.state.notice, isNot(first));
  });
}
