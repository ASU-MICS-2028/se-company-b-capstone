import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/session/session_state.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTokenStorage extends Mock implements TokenStorage {}

void main() {
  late _MockTokenStorage storage;

  setUp(() {
    storage = _MockTokenStorage();
  });

  blocTest<SessionCubit, SessionState>(
    'restore emits authenticated when a stored token exists',
    build: () {
      when(() => storage.readToken()).thenAnswer((_) async => 'tok-123');
      return SessionCubit(storage);
    },
    act: (cubit) => cubit.restore(),
    expect: () => const [SessionState.authenticated('tok-123')],
  );

  blocTest<SessionCubit, SessionState>(
    'restore emits unauthenticated when no stored token exists',
    build: () {
      when(() => storage.readToken()).thenAnswer((_) async => null);
      return SessionCubit(storage);
    },
    act: (cubit) => cubit.restore(),
    expect: () => const [SessionState.unauthenticated()],
  );

  blocTest<SessionCubit, SessionState>(
    'signedIn persists token and emits authenticated, signedOut clears it',
    build: () {
      when(() => storage.saveToken(any())).thenAnswer((_) async {});
      when(() => storage.clearToken()).thenAnswer((_) async {});
      return SessionCubit(storage);
    },
    act: (cubit) async {
      await cubit.signedIn('tok-abc');
      await cubit.signedOut();
    },
    expect: () => const [
      SessionState.authenticated('tok-abc'),
      SessionState.unauthenticated(),
    ],
    verify: (_) {
      verify(() => storage.saveToken('tok-abc')).called(1);
      verify(() => storage.clearToken()).called(1);
    },
  );
}
