import 'dart:convert';

import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/assistant/data/assistant_history.dart';
import 'package:autocare_mobile/features/assistant/domain/entities/assistant_entities.dart';
import 'package:autocare_mobile/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:autocare_mobile/features/assistant/presentation/cubit/assistant_cubit.dart';
import 'package:autocare_mobile/features/assistant/presentation/pages/assistant_page.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/geo_point.dart';
import 'package:autocare_mobile/features/mechanics/domain/repositories/device_location.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_current_location.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/a11y.dart';
import '../../helpers/localized_material_app.dart';

class _MockRepo extends Mock implements AssistantRepository {}

class _Location implements DeviceLocation {
  _Location(this.result);

  final Result<GeoPoint> result;
  var calls = 0;

  @override
  Future<Result<GeoPoint>> current() async {
    calls++;
    return result;
  }
}

const _osu = GeoPoint(5.556, -0.182);

const _kojo = AssistantMechanic(
  id: 'M01',
  name: 'DEMO - Kojo Auto Works',
  neighbourhood: 'Osu',
  distanceKm: 0,
  availability: AvailabilityStatus.available,
  service: 'Brake inspection and repair',
  assessedForService: true,
  isDemo: true,
);
const _labone = AssistantMechanic(
  id: 'M06',
  name: 'Labone Garage',
  neighbourhood: 'Labone',
  distanceKm: 1.7,
  availability: AvailabilityStatus.busy,
  service: 'Brake inspection and repair',
);

const _askWhere = AssistantReply(
  reply: 'Tap Use my location or type your neighbourhood.',
  needsLocation: true,
);
const _found = AssistantReply(
  reply: 'I searched for brake mechanics near you.',
  findMechanic: true,
  mechanics: [_kojo, _labone],
);

void main() {
  late _MockRepo repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockRepo();
    // No location: ask where. With a location: the mechanics.
    when(
      () => repo.send(
        history: any(named: 'history'),
        text: any(named: 'text'),
        audio: any(named: 'audio'),
        imagePath: any(named: 'imagePath'),
        location: any(named: 'location'),
      ),
    ).thenAnswer(
      (inv) async =>
          Success(inv.namedArguments[#location] == null ? _askWhere : _found),
    );
  });

  group('cubit', () {
    test('needs_location, then Use my location resends the question with '
        'the position', () async {
      final location = _Location(const Success(_osu));
      final cubit = AssistantCubit(repo, null, GetCurrentLocation(location));
      await cubit.send(text: 'Find me a mechanic near me');
      expect(cubit.state.messages.last.needsLocation, isTrue);

      expect(await cubit.useMyLocation(), isNull);
      expect(location.calls, 1);
      final verified = verify(
        () => repo.send(
          history: captureAny(named: 'history'),
          text: 'Find me a mechanic near me',
          audio: null,
          imagePath: null,
          location: _osu,
        ),
      )..called(1);
      // The earlier question and the request for a location are context.
      expect(verified.captured.single, hasLength(2));

      final [..., resent, reply] = cubit.state.messages;
      expect(resent.role, ChatRole.user);
      expect(resent.text, 'Find me a mechanic near me');
      expect(resent.sharedLocation, isTrue);
      expect(reply.mechanics, [_kojo, _labone]);
      expect(reply.needsLocation, isFalse);
      expect(cubit.state.typing, isFalse);
    });

    test('location off or denied comes back as the failure; nothing is '
        'sent', () async {
      const denied = LocationFailure('denied', code: 'permission_denied');
      final cubit = AssistantCubit(
        repo,
        null,
        GetCurrentLocation(_Location(const Err(denied))),
      );
      await cubit.send(text: 'Mechanic near me');
      final before = cubit.state;

      expect(await cubit.useMyLocation(), denied);
      expect(cubit.state, before);
      verify(
        () => repo.send(
          history: any(named: 'history'),
          text: any(named: 'text'),
          audio: any(named: 'audio'),
          imagePath: any(named: 'imagePath'),
          location: any(named: 'location'),
        ),
      ).called(1);
    });
  });

  test('saved chats keep the mechanics and flags, never the '
      'coordinates', () async {
    final cubit = AssistantCubit(
      repo,
      AssistantHistory('7'),
      GetCurrentLocation(_Location(const Success(_osu))),
    );
    await cubit.send(text: 'Mechanic near me');
    await cubit.useMyLocation();
    final before = cubit.state.messages;
    await cubit.close();

    final again = AssistantCubit(repo, AssistantHistory('7'));
    await again.resume();
    expect(again.state.messages, before);
    expect(again.state.messages[2].needsLocation, isTrue);
    expect(again.state.messages.last.mechanics, [_kojo, _labone]);

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('assistant_sessions_7')!;
    expect(saved, isNot(contains('5.556')));
    expect(saved, isNot(contains('-0.182')));
    expect(saved, isNot(contains('"lat"')));
    expect(jsonDecode(saved), isA<List<dynamic>>());
  });

  testWidgets('Use my location opens the consent sheet, then the found '
      'mechanics show as cards that open the profile', (tester) async {
    final opened = <String>[];
    final cubit = AssistantCubit(
      repo,
      null,
      GetCurrentLocation(_Location(const Success(_osu))),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      localizedMaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider.value(
          value: cubit,
          child: AssistantPage(onOpenMechanic: opened.add),
        ),
      ),
    );
    await cubit.send(text: 'Mechanic near me');
    await tester.pumpAndSettle();

    expect(find.text('Or type your neighbourhood, like Osu.'), findsOneWidget);
    await expectAccessible(tester);

    await tester.tap(find.widgetWithText(ActionChip, 'Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('Not now'), findsOneWidget); // the F2 consent sheet
    await tester.tap(find.text('Use my location').last);
    await tester.pumpAndSettle();

    expect(find.text('Location shared for this message'), findsOneWidget);
    expect(find.text('Kojo Auto Works'), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('Osu · about 0.0 km'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Busy'), findsOneWidget);
    expect(
      find.text('Checked for brake inspection and repair'),
      findsOneWidget, // Labone Garage was not checked
    );
    expect(find.widgetWithText(ActionChip, 'Use my location'), findsNothing);
    await expectAccessible(tester);

    await tester.tap(find.text('Labone Garage'));
    expect(opened, ['M06']);
  });
}
