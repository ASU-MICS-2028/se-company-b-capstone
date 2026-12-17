import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/assistant/data/assistant_history.dart';
import 'package:autocare_mobile/features/assistant/domain/entities/assistant_entities.dart';
import 'package:autocare_mobile/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:autocare_mobile/features/assistant/presentation/cubit/assistant_cubit.dart';
import 'package:autocare_mobile/features/assistant/presentation/pages/assistant_page.dart';
import 'package:autocare_mobile/features/assistant/presentation/widgets/chat_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/a11y.dart';
import '../../helpers/localized_material_app.dart';

class _MockRepo extends Mock implements AssistantRepository {}

void main() {
  group('parseReply', () {
    test('splits paragraphs and bullets', () {
      final lines = parseReply(
        'Likely causes:\n\n- Worn **belt**\n* Loose pulley\n• Low fluid\nCheck it.',
      );
      expect(lines.map((l) => (l.runtimeType, l.text)), [
        (ReplyParagraph, 'Likely causes:'),
        (ReplyBullet, 'Worn **belt**'),
        (ReplyBullet, 'Loose pulley'),
        (ReplyBullet, 'Low fluid'),
        (ReplyParagraph, 'Check it.'),
      ]);
    });

    test('bold runs pair up; an unpaired marker stays as typed', () {
      const bold = TextStyle(fontWeight: FontWeight.w700);
      String show(List<TextSpan> spans) =>
          spans.map((s) => s.style == bold ? '[${s.text}]' : s.text).join();
      expect(show(boldSpans('a **b** c', bold)), 'a [b] c');
      expect(show(boldSpans('a **b** c **d', bold)), 'a [b] c **d');
      expect(show(boldSpans('plain', bold)), 'plain');
    });
  });

  testWidgets('a reply shows its urgency, list, mechanic button and quick '
      'replies', (tester) async {
    final repo = _MockRepo();
    when(
      () => repo.send(
        history: any(named: 'history'),
        text: any(named: 'text'),
        audio: any(named: 'audio'),
        imagePath: any(named: 'imagePath'),
      ),
    ).thenAnswer(
      (_) async => const Success(
        AssistantReply(
          reply: 'Pull over now.\n- Engine is **overheating**',
          urgency: Urgency.stop,
          suggestions: ['The engine is still hot'],
          findMechanic: true,
        ),
      ),
    );
    var openedMechanics = false;
    await tester.pumpWidget(
      localizedMaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => AssistantCubit(repo),
          child: AssistantPage(onFindMechanic: () => openedMechanics = true),
        ),
      ),
    );

    expect(find.text("What's going on with your car?"), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.text('Warning light on'));
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    expect(find.text("What's going on with your car?"), findsNothing);
    expect(find.text('Stop driving now'), findsOneWidget);
    expect(find.text("This isn't a mechanic's inspection."), findsOneWidget);
    expect(find.text('Pull over now.'), findsOneWidget);
    expect(find.textContaining('**'), findsNothing);
    expect(find.text('The engine is still hot'), findsOneWidget);

    await tester.tap(find.text('Find a mechanic'));
    expect(openedMechanics, isTrue);
  });

  testWidgets('Past chats reopens a chat and swipes one away; End chat '
      'starts fresh', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final history = AssistantHistory('7');
    ChatSession chat(String id, String question, String answer, int day) =>
        ChatSession(
          id: id,
          updatedAt: DateTime(2026, 12, day),
          messages: [
            ChatMessage(id: 1, role: ChatRole.user, text: question),
            ChatMessage(id: 2, role: ChatRole.assistant, text: answer),
          ],
        );
    await history.save(chat('a', 'Brakes squeal', 'Check the pads', 1));
    await history.save(chat('b', 'Car will not start', 'Try the battery', 2));

    await tester.pumpWidget(
      localizedMaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => AssistantCubit(_MockRepo(), history),
          child: const AssistantPage(),
        ),
      ),
    );
    expect(find.byTooltip('End chat'), findsNothing);

    await tester.tap(find.byTooltip('Past chats'));
    await tester.pumpAndSettle();
    expect(find.text('Brakes squeal'), findsOneWidget);
    expect(find.text('Car will not start'), findsOneWidget);

    await tester.tap(find.text('Brakes squeal'));
    await tester.pumpAndSettle();
    expect(find.text('Check the pads'), findsOneWidget);

    await tester.tap(find.byTooltip('Past chats'));
    await tester.pumpAndSettle();
    expect(find.text('Open now'), findsOneWidget);
    await tester.drag(find.text('Car will not start'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Car will not start'), findsNothing);
    expect((await history.all()).map((s) => s.id), ['a']);
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('End chat'));
    await tester.pumpAndSettle();
    expect(find.text('Chat ended. Find it in Past chats.'), findsOneWidget);
    expect(find.text('Check the pads'), findsNothing);
    expect(find.text("What's going on with your car?"), findsOneWidget);
    expect(await history.active(), isNull);
  });

  testWidgets('a capped driver sees the daily limit, not a server error', (
    tester,
  ) async {
    final repo = _MockRepo();
    when(
      () => repo.send(
        history: any(named: 'history'),
        text: any(named: 'text'),
        audio: any(named: 'audio'),
        imagePath: any(named: 'imagePath'),
      ),
    ).thenAnswer(
      (_) async => const Err(
        ServerFailure('limit', code: 'daily_limit', statusCode: 429),
      ),
    );
    await tester.pumpWidget(
      localizedMaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => AssistantCubit(repo),
          child: const AssistantPage(),
        ),
      ),
    );
    await tester.tap(find.text('Warning light on'));
    await tester.pumpAndSettle();
    expect(find.textContaining("today's limit of 30"), findsOneWidget);
  });

  testWidgets('the AI notice shows once per user before a photo or '
      'recording is sent', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final results = <bool>[];
    await tester.pumpWidget(
      localizedMaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => AssistantCubit(_MockRepo(), AssistantHistory('7')),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  results.add(await confirmMediaNotice(context)),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(Anthropic)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(results, [false]);

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(Anthropic)'), findsNothing);
    expect(results, [false, true, true]);
    expect(await AssistantHistory('8').mediaNoticeAccepted(), isFalse);
  });
}
