import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/my_request.dart';
import 'package:autocare_mobile/features/mechanics/domain/repositories/mechanics_repository.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/my_requests_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/widgets/active_request_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/localized_material_app.dart';

class _MockRepository extends Mock implements MechanicsRepository {}

final _now = DateTime.utc(2026, 12, 16, 12);

MyRequest _r(int id, MyRequestStatus s, {Duration ago = Duration.zero}) =>
    MyRequest(
      id: id,
      mechanicId: 'M0$id',
      mechanicName: 'Garage $id',
      title: 'Brake inspection and repair',
      status: s,
      isDemo: false,
      createdAt: _now.subtract(ago + const Duration(hours: 1)),
      respondedAt: s == MyRequestStatus.pending ? null : _now.subtract(ago),
    );

void main() {
  test('picks the newest pending, else a recent answer, else nothing', () {
    final p1 = _r(1, MyRequestStatus.pending);
    final p2 = _r(2, MyRequestStatus.pending);
    final a = _r(3, MyRequestStatus.accepted);
    final oldDecline = _r(
      4,
      MyRequestStatus.declined,
      ago: const Duration(days: 3),
    );
    final c = _r(5, MyRequestStatus.cancelled);
    expect(activeRequest([a, p1, p2], _now), p1);
    expect(activeRequest([c, a], _now), a);
    expect(activeRequest([c, oldDecline], _now), isNull);
    expect(activeRequest(const [], _now), isNull);
  });

  Future<void> pump(
    WidgetTester tester,
    List<MyRequest> rows, {
    VoidCallback? opened,
  }) async {
    final repo = _MockRepository();
    when(() => repo.getMyRequests()).thenAnswer((_) async => Success(rows));
    await tester.pumpWidget(
      localizedMaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: BlocProvider(
            create: (_) => MyRequestsCubit(repo)..load(),
            child: ActiveRequestCard(
              now: () => _now,
              onOpen: () async => opened?.call(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('hidden when nothing is open', (tester) async {
    await pump(tester, [_r(1, MyRequestStatus.cancelled)]);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('pending shows the wait, the count of others, and opens', (
    tester,
  ) async {
    var opened = false;
    await pump(tester, [
      _r(1, MyRequestStatus.pending),
      _r(2, MyRequestStatus.pending),
    ], opened: () => opened = true);
    expect(
      find.text('Waiting for Garage 1 to accept or decline.'),
      findsOneWidget,
    );
    expect(find.text('+1 more waiting'), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
  });
}
