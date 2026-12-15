import 'package:autocare_mobile/core/session/session_state.dart';
import 'package:autocare_mobile/core/session/token_claims.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/mechanic_app/fixtures.dart';

void main() {
  test('reads the role from a backend-shaped token', () {
    expect(roleFromToken(tokenFor('mechanic')), 'mechanic');
    expect(roleFromToken(tokenFor('driver')), 'driver');
  });

  test('returns null for a token it cannot read', () {
    expect(roleFromToken('valid-token'), isNull);
    expect(roleFromToken(''), isNull);
    expect(roleFromToken('!!!.sig'), isNull);
  });

  test('only a signed-in mechanic token makes the session a mechanic', () {
    expect(SessionState.authenticated(tokenFor('mechanic')).isMechanic, isTrue);
    expect(SessionState.authenticated(tokenFor('driver')).isMechanic, isFalse);
    expect(const SessionState.authenticated('opaque').isMechanic, isFalse);
    expect(const SessionState.unauthenticated().isMechanic, isFalse);
  });
}
