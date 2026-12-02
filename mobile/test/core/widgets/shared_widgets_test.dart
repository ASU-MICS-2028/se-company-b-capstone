import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/widgets/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light(),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets('AppButton disables taps while loading and supports all variants', (
    tester,
  ) async {
    var tapped = 0;

    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            AppPrimaryButton(
              label: 'Save',
              isLoading: true,
              onPressed: () => tapped++,
            ),
            AppButton(
              label: 'Secondary',
              variant: AppButtonVariant.secondary,
              onPressed: () => tapped++,
            ),
            AppButton(
              label: 'Ghost',
              variant: AppButtonVariant.ghost,
              onPressed: () => tapped++,
            ),
          ],
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppPrimaryButton));
    expect(tapped, 0);

    await tester.tap(find.text('Secondary'));
    await tester.tap(find.text('Ghost'));
    expect(tapped, 2);
  });

  testWidgets('AppErrorBanner displays message and invokes retry', (
    tester,
  ) async {
    var retried = false;

    await tester.pumpWidget(
      _wrap(
        AppErrorBanner(
          message: 'Connection failed',
          onRetry: () => retried = true,
        ),
      ),
    );

    expect(find.text('Connection failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('AppStatusChip renders accessible symbol + label for every status', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          children: [
            AppStatusChip(status: ReminderStatus.overdue),
            AppStatusChip(status: ReminderStatus.approaching),
            AppStatusChip(status: ReminderStatus.upToDate),
            AppStatusChip(status: ReminderStatus.scheduleUnknown),
          ],
        ),
      ),
    );

    expect(find.text('!!'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('!'), findsOneWidget);
    expect(find.text('Approaching'), findsOneWidget);
    expect(find.text('✓'), findsOneWidget);
    expect(find.text('Up to date'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(find.text('Schedule unknown'), findsOneWidget);
  });

  testWidgets('AppTag distinguishes solid Assessed from dashed Self-reported', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Wrap(
          children: [
            AppTag(kind: AppTagKind.assessed),
            AppTag(kind: AppTagKind.selfReported),
            AppTag(kind: AppTagKind.pending),
            AppTag(kind: AppTagKind.demo),
            AppTag(kind: AppTagKind.unavailable),
            AppTag(kind: AppTagKind.suspended),
          ],
        ),
      ),
    );

    expect(find.text('Assessed by Nkenten'), findsOneWidget);
    expect(find.text('Self-reported, not checked'), findsOneWidget);
    expect(find.text('Assessment pending'), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('Suspended'), findsOneWidget);
  });

  testWidgets('AppOptionTile, AppCheckbox, and AppReminderRow handle interactions', (
    tester,
  ) async {
    var optionSelected = false;
    var checked = false;
    var rowTapped = false;

    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            AppOptionTile(
              label: 'Normal driving',
              hint: 'Mostly paved roads',
              selected: optionSelected,
              onTap: () => optionSelected = true,
            ),
            AppCheckbox(
              label: 'Oil met manufacturer spec',
              checked: checked,
              onChanged: (v) => checked = v,
            ),
            AppReminderRow(
              title: 'Engine oil and filter',
              statusLine: 'Overdue · 400 km ago',
              status: ReminderStatus.overdue,
              onTap: () => rowTapped = true,
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Normal driving'));
    await tester.tap(find.text('Oil met manufacturer spec'));
    await tester.tap(find.text('Engine oil and filter'));

    expect(optionSelected, isTrue);
    expect(checked, isTrue);
    expect(rowTapped, isTrue);
  });

  testWidgets('Dark theme supplies dark AutoCareColors extension', (
    tester,
  ) async {
    late AutoCareColors resolved;
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) {
            resolved = context.colors;
            return const SizedBox.shrink();
          },
        ),
        theme: AppTheme.dark(),
      ),
    );

    expect(resolved.stage, AppColors.darkStage);
    expect(resolved.accent, AppColors.darkAccent);
    expect(resolved.ink, AppColors.darkInk);
  });
}
