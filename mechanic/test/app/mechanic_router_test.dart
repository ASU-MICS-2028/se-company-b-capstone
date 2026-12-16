import 'package:autocare_mechanic/app/mechanic_router.dart';
import 'package:autocare_mechanic/app/mechanic_shell.dart';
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
import 'package:autocare_mobile/features/auth/presentation/pages/wrong_app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockJobRequestsRepository extends Mock
    implements JobRequestsRepository {}

class _MockMyListingRepository extends Mock implements MyListingRepository {}

void main() {
  late SessionCubit sessionCubit;
  late _MockAuthRepository authRepository;
  late _MockMyListingRepository listingRepository;
  late _MockJobRequestsRepository requestsRepository;

  setUp(() {
    sessionCubit = SessionCubit(_InMemoryTokenStorage());
    authRepository = _MockAuthRepository();
    listingRepository = _MockMyListingRepository();
    requestsRepository = _MockJobRequestsRepository();
    when(
      () => requestsRepository.getRequests(),
    ).thenAnswer((_) async => Success([jobRequest()]));
    when(
      () => listingRepository.getListing(),
    ).thenAnswer((_) async => Success(listing()));
  });

  tearDown(() => sessionCubit.close());

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final router = MechanicRouter.create(
      sessionCubit: sessionCubit,
      authBlocFactory: () =>
          AuthBloc(authRepository: authRepository, sessionCubit: sessionCubit),
      myListingCubitFactory: () => MyListingCubit(listingRepository),
      requestsCubitFactory: () => RequestsCubit(requestsRepository),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('signed out, it opens on log-in with no sign-up', (tester) async {
    await sessionCubit.signedOut();
    await pumpApp(tester);

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Create an account'), findsNothing);
    expect(find.textContaining('Mechanic?'), findsNothing);
    expect(find.bySemanticsLabel('Back'), findsNothing);
  });

  testWidgets('a mechanic lands on My listing and switches tabs', (
    tester,
  ) async {
    await sessionCubit.signedIn(tokenFor('mechanic'));
    await pumpApp(tester);

    expect(find.byType(MechanicShell), findsOneWidget);
    expect(find.byType(MyListingPage), findsOneWidget);

    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestsPage), findsOneWidget);
    expect(find.text("Car won't start"), findsOneWidget);

    await tester.tap(find.text('My listing'));
    await tester.pumpAndSettle();
    expect(find.byType(MyListingPage), findsOneWidget);

    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('a driver is pointed to the AutoCare app', (tester) async {
    await sessionCubit.signedIn(tokenFor('driver'));
    final router = await pumpApp(tester);

    expect(find.byType(WrongAppPage), findsOneWidget);
    expect(find.text('This app is for mechanics'), findsOneWidget);

    router.go(MechanicRoutes.requests);
    await tester.pumpAndSettle();
    expect(find.byType(RequestsPage), findsNothing);
    verifyNever(() => requestsRepository.getRequests());
    verifyNever(() => listingRepository.getListing());

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
