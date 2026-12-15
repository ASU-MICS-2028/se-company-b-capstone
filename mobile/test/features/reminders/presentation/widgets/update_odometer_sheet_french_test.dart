import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/reminders/presentation/widgets/update_odometer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_material_app.dart';

void main() {
  testWidgets('the odometer hint uses French wording', (tester) async {
    await tester.pumpWidget(
      localizedMaterialApp(
        locale: const Locale('fr'),
        theme: AppTheme.light(),
        home: Scaffold(
          body: UpdateOdometerSheet(
            onSave:
                ({
                  required int odometerKm,
                  required bool confirmLower,
                  required bool confirmJump,
                }) async => const Err(NetworkFailure()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ex. 53 400'), findsOneWidget);
    expect(find.text('e.g. 53 400'), findsNothing);
  });
}
