import 'dart:async';

import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/health/domain/entities/health_entity.dart';
import 'package:autocare_mobile/features/health/domain/usecases/get_health_status.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_bloc.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_event.dart';
import 'package:autocare_mobile/features/health/presentation/pages/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../helpers/localized_material_app.dart';
import '../../../../helpers/a11y.dart';

class _MockGetHealthStatus extends Mock implements GetHealthStatus {}

void main() {
  late _MockGetHealthStatus getHealthStatus;

  const sampleHealth = HealthEntity(status: 'ok', version: '0.1.0', db: 'ok');

  setUp(() {
    getHealthStatus = _MockGetHealthStatus();
  });

  Widget buildApp() {
    return localizedMaterialApp(
      theme: AppTheme.light(),
      home: BlocProvider<HealthBloc>(
        create: (_) =>
            HealthBloc(getHealthStatus: getHealthStatus)
              ..add(const HealthCheckRequested()),
        child: const HomePage(),
      ),
    );
  }

  testWidgets('shows checking state then loaded health status', (tester) async {
    final completer = Completer<Result<HealthEntity>>();
    when(() => getHealthStatus()).thenAnswer((_) => completer.future);

    await tester.pumpWidget(buildApp());
    expect(find.text('API: checking…'), findsOneWidget);

    completer.complete(const Success(sampleHealth));
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);
  });

  testWidgets('shows unreachable on error and retries via HealthBloc', (
    tester,
  ) async {
    var attempts = 0;
    when(() => getHealthStatus()).thenAnswer((_) async {
      attempts++;
      if (attempts == 1) {
        return const Err(NetworkFailure());
      }
      return const Success(sampleHealth);
    });

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    expect(find.text('API: unreachable'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);
    expect(attempts, 2);
  });
}
