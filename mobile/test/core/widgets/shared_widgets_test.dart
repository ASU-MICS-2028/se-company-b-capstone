import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/widgets/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/localized_material_app.dart';

Widget _wrap(Widget child, {ThemeData? theme}) {
  return localizedMaterialApp(
    theme: theme ?? AppTheme.light(),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets(
    'AppButton disables taps while loading and supports all variants',
    (tester) async {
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
    },
  );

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

  testWidgets(
    'AppStatusChip renders accessible symbol + label for every status',
    (tester) async {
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
    },
  );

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

  testWidgets(
    'AppOptionTile, AppCheckbox, and AppReminderRow handle interactions',
    (tester) async {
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
    },
  );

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

  testWidgets('AppButton shakes horizontally when shakeTrigger increments', (
    tester,
  ) async {
    var trigger = 0;
    late StateSetter setLocalState;

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            setLocalState = setState;
            return AppButton(
              label: 'Submit',
              shakeTrigger: trigger,
              onPressed: () {},
            );
          },
        ),
      ),
    );

    final initialLeft = tester.getTopLeft(find.text('Submit')).dx;
    setLocalState(() => trigger = 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    final shakenLeft = tester.getTopLeft(find.text('Submit')).dx;
    expect(shakenLeft, isNot(closeTo(initialLeft, 0.5)));

    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Submit')).dx,
      closeTo(initialLeft, 0.1),
    );
  });

  testWidgets('AppButton skips shake motion when Reduce motion is enabled', (
    tester,
  ) async {
    var trigger = 0;
    late StateSetter setLocalState;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              setLocalState = setState;
              return AppButton(
                label: 'Submit',
                shakeTrigger: trigger,
                onPressed: () {},
              );
            },
          ),
        ),
      ),
    );

    final initialLeft = tester.getTopLeft(find.text('Submit')).dx;
    setLocalState(() => trigger = 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    expect(
      tester.getTopLeft(find.text('Submit')).dx,
      closeTo(initialLeft, 0.1),
    );
  });

  testWidgets('shared widgets speak French when the app is in French', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedMaterialApp(
        locale: const Locale('fr'),
        theme: AppTheme.light(),
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const AppStatusChip(status: ReminderStatus.overdue),
                  const AppStatusChip(status: ReminderStatus.scheduleUnknown),
                  const AppTag(kind: AppTagKind.assessed),
                  AppErrorBanner(message: 'x', onRetry: () {}),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('En retard'), findsOneWidget);
    expect(find.text('Calendrier inconnu'), findsOneWidget);
    expect(find.text('Évalué par Nkenten'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
