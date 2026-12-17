import 'package:autocare_mechanic/app/mechanic_router.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/job_request.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/job_requests_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/my_listing_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/my_listing_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/requests_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/my_listing_page.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/requests_page.dart';
import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../features/mechanic_app/fixtures.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;
}

class _MockJobRequestsRepository extends Mock
    implements JobRequestsRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockMyListingRepository extends Mock implements MyListingRepository {}

void main() {
  const poll = Duration(seconds: 30);
  final first = jobRequest(id: 12);
  final second = jobRequest(
    id: 13,
    title: 'Flat tyre',
    neighbourhood: 'Labone',
  );
  const banner = 'New request: Flat tyre near Labone';

  late SessionCubit sessionCubit;
  late _MockJobRequestsRepository requests;
  late _MockMyListingRepository listingRepo;
  late List<JobRequest> serverList;

  setUp(() {
    sessionCubit = SessionCubit(_InMemoryTokenStorage());
    requests = _MockJobRequestsRepository();
    listingRepo = _MockMyListingRepository();
    serverList = [first];
    when(
      () => requests.getRequests(),
    ).thenAnswer((_) async => Success(serverList));
    when(
      () => listingRepo.getListing(),
    ).thenAnswer((_) async => Success(listing()));
  });

  tearDown(() => sessionCubit.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await sessionCubit.signedIn(tokenFor('mechanic'));
    final router = MechanicRouter.create(
      sessionCubit: sessionCubit,
      authBlocFactory: () => AuthBloc(
        authRepository: _MockAuthRepository(),
        sessionCubit: sessionCubit,
      ),
      myListingCubitFactory: () => MyListingCubit(listingRepo),
      requestsCubitFactory: () => RequestsCubit(requests),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();
  }

  Future<void> wait(WidgetTester tester, Duration d) async {
    await tester.pump(d);
    await tester.pump();
  }

  testWidgets('the Requests tab counts pending requests, none at 0', (
    tester,
  ) async {
    serverList = [
      first,
      second,
      jobRequest(id: 11, status: RequestStatus.accepted),
    ];
    await pumpApp(tester);
    expect(find.bySemanticsLabel('Requests, 2 new'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    serverList = [];
    await wait(tester, poll);
    expect(find.bySemanticsLabel('Requests'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('new')), findsNothing);
  });

  testWidgets('requests already there at sign-in are badged, not announced', (
    tester,
  ) async {
    serverList = [second, first];
    await pumpApp(tester);
    expect(find.bySemanticsLabel('Requests, 2 new'), findsOneWidget);
    expect(find.text(banner), findsNothing);
  });

  testWidgets('polling finds a new request and announces it once', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(MyListingPage), findsOneWidget);

    serverList = [second, first];
    await wait(tester, poll);
    expect(find.text(banner), findsOneWidget);
    expect(find.bySemanticsLabel('Requests, 2 new'), findsOneWidget);

    // A snackbar with an action stays until dismissed.
    ScaffoldMessenger.of(
      tester.element(find.text(banner)),
    ).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    expect(find.text(banner), findsNothing);
    await wait(tester, poll);
    expect(find.text(banner), findsNothing, reason: 'already announced');
  });

  testWidgets('View opens Requests', (tester) async {
    await pumpApp(tester);
    serverList = [second, first];
    await wait(tester, poll);
    await tester.pumpAndSettle();

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestsPage), findsOneWidget);
    expect(find.text('Flat tyre'), findsOneWidget);
  });

  testWidgets('polling stops in the background and checks on return', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpApp(tester);
    clearInteractions(requests);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await wait(tester, poll * 3);
    verifyNever(() => requests.getRequests());

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    verify(() => requests.getRequests()).called(1);
    await wait(tester, poll);
    verify(() => requests.getRequests()).called(1);
  });

  testWidgets('signing out stops polling', (tester) async {
    await pumpApp(tester);
    await sessionCubit.signedOut();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    clearInteractions(requests);

    await wait(tester, poll * 2);
    verifyNever(() => requests.getRequests());
  });
}
