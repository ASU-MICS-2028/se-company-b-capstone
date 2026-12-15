import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/comfort/comfort_settings_sheet.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _NoTokenStorage implements TokenStorage {
  @override
  Future<String?> readToken() async => null;
  @override
  Future<void> saveToken(String token) async {}
  @override
  Future<void> clearToken() async {}
}

GoRouter _router() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, _) => Scaffold(
        body: TextButton(
          onPressed: () => context.push('/settings'),
          child: const Text('open'),
        ),
      ),
    ),
    GoRoute(
      path: '/settings',
      builder: (_, _) => const Scaffold(
        body: SingleChildScrollView(child: ComfortSettingsCard()),
      ),
    ),
  ],
);

void main() {
  late SessionCubit sessionCubit;

  setUp(() => sessionCubit = SessionCubit(_NoTokenStorage()));
  tearDown(() => sessionCubit.close());

  Future<GoRouter> pumpSettings(
    WidgetTester tester,
    AppLanguage language,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final comfort = ComfortCubit(
      InMemoryComfortStorage(ComfortState(language: language)),
    );
    addTearDown(comfort.close);
    await comfort.load();
    await tester.pumpWidget(
      AutoCareApp(
        router: router,
        sessionCubit: sessionCubit,
        comfortCubit: comfort,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('a saved French choice shows the settings in French', (
    tester,
  ) async {
    await pumpSettings(tester, AppLanguage.french);
    expect(find.text('Langue'), findsOneWidget);
  });

  testWidgets('a phone in an unsupported language gets English', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ak')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpSettings(tester, AppLanguage.system);
    expect(find.text('Language'), findsOneWidget);
  });

  testWidgets('a phone set to French gets French', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'CI')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpSettings(tester, AppLanguage.system);
    expect(find.text('Langue'), findsOneWidget);
  });

  testWidgets('switching to Français updates the screen in place', (
    tester,
  ) async {
    final router = await pumpSettings(tester, AppLanguage.english);
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();

    expect(find.text('Langue'), findsOneWidget);
    expect(find.text('Gros caractères'), findsOneWidget);
    // Still on the pushed settings page, with the home page beneath it.
    expect(find.byType(ComfortSettingsCard), findsOneWidget);
    expect(router.canPop(), isTrue);
  });
}
