import 'dart:async';

import 'package:autocare_mobile/api/health_service.dart';
import 'package:autocare_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows checking state then API health status', (tester) async {
    final completer = Completer<HealthInfo>();

    await tester.pumpWidget(AutoCareApp(loadHealth: () => completer.future));

    expect(find.text('API: checking…'), findsOneWidget);

    completer.complete(
      const HealthInfo(status: 'ok', version: '0.1.0', db: 'ok'),
    );
    await tester.pumpAndSettle();

    expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);
  });

  testWidgets('shows unreachable on error and recovers on retry', (
    tester,
  ) async {
    var attempts = 0;

    await tester.pumpWidget(
      AutoCareApp(
        loadHealth: () async {
          attempts++;
          if (attempts == 1) {
            throw Exception('offline');
          }
          return const HealthInfo(status: 'ok', version: '0.1.0', db: 'ok');
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('API: unreachable'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);
    expect(attempts, 2);
  });
}
