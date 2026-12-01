import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/widgets/app_feedback.dart';
import 'package:autocare_mobile/core/widgets/app_primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AppPrimaryButton disables taps while loading', (tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AppPrimaryButton(
            label: 'Save',
            isLoading: true,
            onPressed: () => tapped++,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(tapped, 0);
  });

  testWidgets('AppErrorBanner displays message and invokes retry', (
    tester,
  ) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AppErrorBanner(
            message: 'Connection failed',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Connection failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });
}
