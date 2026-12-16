import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/auth/data/models/auth_session_model.dart';
import 'package:autocare_mobile/features/auth/data/models/user_model.dart';
import 'package:autocare_mobile/features/auth/data/verification_api.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/garage_cubit.dart';

class _Vehicles extends Mock implements VehiclesRepository {}

class _Auth extends Mock implements AuthRepository {}

class _MemoryTokens implements TokenStorage {
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> saveToken(String t) async => token = t;
  @override
  Future<void> clearToken() async => token = null;
}

/// The code is 246810; anything else is wrong with tries counting down.
class _FakeApi extends VerificationApi {
  _FakeApi()
    : super(
        ApiClient(
          client: MockClient((_) async => http.Response('{}', 200)),
          baseUrl: 'http://api.test',
        ),
      );

  int tries = 5;
  int sends = 0;
  String? resetWith;

  @override
  Future<UserModel> me() async => const UserModel(
    id: 1,
    fullName: 'Ama Mensah',
    phone: '+233241234567',
    role: 'driver',
    verified: false,
  );

  @override
  Future<CodeSent> sendCode() async {
    sends++;
    return const CodeSent(sentTo: '+233 •••• 4567', resendAfter: 60);
  }

  @override
  Future<void> verify(String code) async {
    if (code == '246810') return;
    tries--;
    throw ApiException(
      statusCode: 400,
      code: 'invalid_code',
      message: "That code isn't right",
      details: {'tries_left': tries},
    );
  }

  @override
  Future<void> forgotPassword(String login) async {}

  @override
  Future<AuthSessionModel> resetPassword({
    required String login,
    required String code,
    required String password,
  }) async {
    resetWith = '$login/$code/$password';
    return AuthSessionModel.fromJson({
      'access_token': 'new-access',
      'refresh_token': 'new-refresh',
      'expires_in': 60,
      'user': {'id': 1, 'full_name': 'Ama Mensah', 'role': 'driver'},
    });
  }
}

void main() {
  late SessionCubit session;
  late _FakeApi api;
  late _Vehicles vehicles;

  setUp(() {
    vehicles = _Vehicles();
    when(
      () => vehicles.listVehicles(),
    ).thenAnswer((_) async => const Success([]));
    session = SessionCubit(_MemoryTokens());
    api = _FakeApi();
  });

  tearDown(() => session.close());

  Future<GoRouterHolder> start(WidgetTester tester, {String? at}) async {
    final router = AppRouter.create(
      sessionCubit: session,
      initialLocation: at ?? AppRoutes.garage,
      verificationApiFactory: () => api,
      authBlocFactory: () =>
          AuthBloc(authRepository: _Auth(), sessionCubit: session),
      garageCubitFactory: () => GarageCubit(vehicles),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(AutoCareApp(router: router, sessionCubit: session));
    await tester.pumpAndSettle();
    return GoRouterHolder(router);
  }

  testWidgets('a new account must enter its code, then sees A7', (
    tester,
  ) async {
    await session.signedIn('t', justRegistered: true, verified: false);
    final r = await start(tester);
    expect(r.location, AppRoutes.verify);
    expect(find.textContaining('+233 •••• 4567'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('verify_code_field')),
      '111111',
    );
    await tester.pumpAndSettle();
    expect(find.text("That code isn't right. 4 tries left."), findsOneWidget);
    expect(r.location, AppRoutes.verify);

    await tester.enterText(
      find.byKey(const Key('verify_code_field')),
      '246810',
    );
    await tester.pumpAndSettle();
    expect(session.state.needsVerification, isFalse);
    expect(r.location, AppRoutes.accountCreated);
  });

  testWidgets('resend waits 60 seconds, then sends', (tester) async {
    await session.signedIn('t', verified: false);
    await start(tester);
    expect(find.text('Send a new code in 60s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.byKey(const Key('resend_code_button')));
    await tester.pumpAndSettle();
    expect(api.sends, 1);
    expect(find.text('New code sent to +233 •••• 4567.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
  });

  testWidgets('a 403 verification_required mid-session opens the code screen', (
    tester,
  ) async {
    await session.signedIn('t');
    final r = await start(tester, at: AppRoutes.forgotPassword);
    expect(r.location, AppRoutes.garage);
    session.verificationRequired();
    await tester.pumpAndSettle();
    expect(r.location, AppRoutes.verify);
    await tester.pump(const Duration(seconds: 61));
  });

  testWidgets('the log-in link opens reset password; back returns', (
    tester,
  ) async {
    await session.signedOut();
    final r = await start(tester, at: AppRoutes.login);
    final link = find.byKey(const Key('login_forgot_password_link'));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(r.location, AppRoutes.forgotPassword);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(r.location, AppRoutes.login);
  });

  testWidgets('forgot password: code and new password sign this phone in', (
    tester,
  ) async {
    await session.signedOut();
    final r = await start(tester, at: AppRoutes.forgotPassword);
    await tester.enterText(
      find.byKey(const Key('forgot_login_field')),
      '0241234567',
    );
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('forgot_code_field')),
      '135790',
    );
    await tester.enterText(
      find.byKey(const Key('forgot_password_field')),
      'New-pass-2026',
    );
    await tester.tap(find.text('Set new password'));
    await tester.pumpAndSettle();
    expect(api.resetWith, '0241234567/135790/New-pass-2026');
    expect(session.state.token, 'new-access');
    expect(r.location, AppRoutes.garage);
    await tester.pump(const Duration(seconds: 61));
  });
}

class GoRouterHolder {
  GoRouterHolder(this.router);
  final dynamic router;
  String get location =>
      router.routerDelegate.currentConfiguration.uri.path as String;
}
