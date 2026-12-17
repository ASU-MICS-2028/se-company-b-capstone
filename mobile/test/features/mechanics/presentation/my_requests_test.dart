import 'dart:convert';

import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/push/push_focus.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/my_request.dart';
import 'package:autocare_mobile/features/mechanics/domain/repositories/mechanics_repository.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/my_requests_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/my_requests_state.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/my_requests_page.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/localized_material_app.dart';
import '../data/mechanics_repository_impl_test.dart' show repositoryFor;

class _MockRepository extends Mock implements MechanicsRepository {}

MyRequest _request(
  int id,
  MyRequestStatus status, {
  String? phone,
  bool isDemo = false,
}) => MyRequest(
  id: id,
  mechanicId: 'M0$id',
  mechanicName: isDemo ? 'DEMO - Kojo Auto Works' : 'Garage $id',
  title: 'Brake inspection and repair',
  status: status,
  isDemo: isDemo,
  createdAt: DateTime.utc(2026, 12, 15, 10),
  mechanicPhone: phone,
);

void main() {
  late _MockRepository repo;
  final pending = _request(1, MyRequestStatus.pending);
  final cancelled = _request(1, MyRequestStatus.cancelled);
  final accepted = _request(
    2,
    MyRequestStatus.accepted,
    phone: '+233200000003',
  );
  final declined = _request(3, MyRequestStatus.declined);
  final demoAccepted = _request(4, MyRequestStatus.accepted, isDemo: true);

  setUp(() => repo = _MockRepository());

  group('data', () {
    test('parses every status and the phone, and posts the cancel', () async {
      late http.Request sent;
      final r = repositoryFor((request) async {
        sent = request;
        Map<String, dynamic> row(int id, String status) => {
          'id': id,
          'mechanic_id': 'M01',
          'mechanic_name': 'Garage',
          'title': 'Brakes',
          'neighbourhood': 'Osu',
          'vehicle': null,
          'note': null,
          'status': status,
          'is_demo': false,
          'created_at': '2026-12-15T10:00:00Z',
          'responded_at': null,
          'mechanic_phone': status == 'accepted' ? '+233200000003' : null,
        };
        if (request.method == 'POST') {
          return http.Response(jsonEncode(row(9, 'cancelled')), 200);
        }
        return http.Response(
          jsonEncode([
            for (final (i, s) in [
              'pending',
              'accepted',
              'declined',
              'cancelled',
            ].indexed)
              row(i, s),
          ]),
          200,
        );
      });

      final list = (await r.getMyRequests() as Success<List<MyRequest>>).value;
      expect(sent.url.path, '/api/v1/me/requests');
      expect(list.map((e) => e.status), MyRequestStatus.values);
      expect(list.map((e) => e.mechanicPhone), [
        null,
        '+233200000003',
        null,
        null,
      ]);

      final done = (await r.cancelRequest(9) as Success<MyRequest>).value;
      expect(sent.url.path, '/api/v1/me/requests/9/cancel');
      expect(done.status, MyRequestStatus.cancelled);
    });
  });

  group('MyRequestsCubit', () {
    blocTest<MyRequestsCubit, MyRequestsState>(
      'loads the list',
      setUp: () => when(
        () => repo.getMyRequests(),
      ).thenAnswer((_) async => Success([pending, accepted])),
      build: () => MyRequestsCubit(repo),
      act: (c) => c.load(),
      expect: () => [
        MyRequestsState(
          status: MyRequestsStatus.loaded,
          requests: [pending, accepted],
        ),
      ],
    );

    blocTest<MyRequestsCubit, MyRequestsState>(
      'a failed refresh keeps the list and says so',
      setUp: () => when(
        () => repo.getMyRequests(),
      ).thenAnswer((_) async => const Err(NetworkFailure())),
      build: () => MyRequestsCubit(repo),
      seed: () =>
          MyRequestsState(status: MyRequestsStatus.loaded, requests: [pending]),
      act: (c) => c.load(),
      expect: () => [
        MyRequestsState(
          status: MyRequestsStatus.loaded,
          requests: [pending],
          notice: const MyRequestsNotice(1, failure: NetworkFailure()),
        ),
      ],
    );

    blocTest<MyRequestsCubit, MyRequestsState>(
      'cancelling swaps in the cancelled request',
      setUp: () => when(
        () => repo.cancelRequest(1),
      ).thenAnswer((_) async => Success(cancelled)),
      build: () => MyRequestsCubit(repo),
      seed: () =>
          MyRequestsState(status: MyRequestsStatus.loaded, requests: [pending]),
      act: (c) => c.cancel(1),
      expect: () => [
        MyRequestsState(
          status: MyRequestsStatus.loaded,
          requests: [pending],
          busyId: 1,
        ),
        MyRequestsState(
          status: MyRequestsStatus.loaded,
          requests: [cancelled],
          notice: const MyRequestsNotice(1),
        ),
      ],
    );

    blocTest<MyRequestsCubit, MyRequestsState>(
      'the garage answered first: says so and reloads',
      setUp: () {
        when(() => repo.cancelRequest(1)).thenAnswer(
          (_) async => const Err(
            ServerFailure('x', code: 'request_closed', statusCode: 409),
          ),
        );
        when(() => repo.getMyRequests()).thenAnswer(
          (_) async => Success([_request(1, MyRequestStatus.accepted)]),
        );
      },
      build: () => MyRequestsCubit(repo),
      seed: () =>
          MyRequestsState(status: MyRequestsStatus.loaded, requests: [pending]),
      act: (c) => c.cancel(1),
      skip: 2,
      expect: () => [
        MyRequestsState(
          status: MyRequestsStatus.loaded,
          requests: [_request(1, MyRequestStatus.accepted)],
          notice: const MyRequestsNotice(
            1,
            failure: ServerFailure(
              'x',
              code: 'request_closed',
              statusCode: 409,
            ),
          ),
        ),
      ],
    );
  });

  group('My requests page', () {
    Future<List<String>> pump(
      WidgetTester tester,
      List<MyRequest> requests, {
      Locale locale = const Locale('en'),
    }) async {
      final dialled = <String>[];
      when(
        () => repo.getMyRequests(),
      ).thenAnswer((_) async => Success(requests));
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          home: BlocProvider(
            create: (_) => MyRequestsCubit(repo)..load(),
            child: MyRequestsPage(
              onFindMechanic: () {},
              dial: (phone) async {
                dialled.add(phone);
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return dialled;
    }

    testWidgets('a tapped push outlines that request and clears', (
      tester,
    ) async {
      pushFocusRequest.value = 3;
      await pump(tester, [pending, accepted, declined]);
      expect(pushFocusRequest.value, isNull);
      bool outlined(String name) {
        final box = tester.widget<Container>(
          find
              .ancestor(of: find.text(name), matching: find.byType(Container))
              .last,
        );
        return (box.decoration! as BoxDecoration).border != null;
      }

      expect(outlined('Garage 3'), isTrue);
      expect(outlined('Garage 2'), isFalse);
    });

    testWidgets('shows each status and what happens next', (tester) async {
      tester.view.physicalSize = const Size(1080, 3000);
      addTearDown(tester.view.reset);
      final dialled = await pump(tester, [
        pending,
        accepted,
        declined,
        _request(5, MyRequestStatus.cancelled),
      ]);
      await expectAccessible(tester);

      expect(find.text('My requests'), findsOneWidget);
      expect(find.text('Waiting for reply'), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Garage 2 accepted and will call you.'), findsOneWidget);
      expect(find.text('Cancel request'), findsOneWidget);

      await tester.tap(find.text('Call the garage'));
      await tester.pumpAndSettle();
      expect(dialled, ['+233200000003']);
    });

    testWidgets('a demo garage never dials (D-007)', (tester) async {
      final dialled = await pump(tester, [demoAccepted]);
      await tester.tap(find.text('Call the garage'));
      await tester.pumpAndSettle();
      expect(dialled, isEmpty);
      expect(find.text('Call Kojo Auto Works'), findsOneWidget);
    });

    testWidgets('cancel asks first, then marks it cancelled', (tester) async {
      when(
        () => repo.cancelRequest(1),
      ).thenAnswer((_) async => Success(cancelled));
      await pump(tester, [pending]);

      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this request?'), findsOneWidget);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      verifyNever(() => repo.cancelRequest(any()));

      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel request').last);
      await tester.pumpAndSettle();
      verify(() => repo.cancelRequest(1)).called(1);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Request cancelled'), findsOneWidget);
    });

    testWidgets('pull to refresh asks again', (tester) async {
      await pump(tester, [pending]);
      when(() => repo.getMyRequests()).thenAnswer(
        (_) async => Success([_request(1, MyRequestStatus.accepted)]),
      );
      await tester.fling(find.text('My requests'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Accepted'), findsOneWidget);
    });

    testWidgets('empty, in French', (tester) async {
      await pump(tester, const [], locale: const Locale('fr'));
      await expectAccessible(tester);
      expect(find.text('Mes demandes'), findsOneWidget);
      expect(find.text('Trouver un mécanicien'), findsOneWidget);
    });
  });
}
