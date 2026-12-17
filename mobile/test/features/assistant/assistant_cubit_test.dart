import 'dart:async';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/assistant/domain/entities/assistant_entities.dart';
import 'package:autocare_mobile/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:autocare_mobile/features/assistant/presentation/cubit/assistant_cubit.dart';
import 'package:autocare_mobile/features/assistant/presentation/cubit/assistant_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements AssistantRepository {}

void main() {
  late _MockRepo repo;
  const clip = AudioClip(
    path: '/tmp/engine.wav',
    duration: Duration(seconds: 7),
  );
  const sound = SoundMatch(
    label: 'worn_belt',
    confidence: 0.87,
    top: [SoundGuess(label: 'worn_belt', confidence: 0.87)],
  );
  const user = ChatMessage(
    id: 1,
    role: ChatRole.user,
    text: 'It squeals',
    audio: clip,
  );

  setUp(() => repo = _MockRepo());

  void stubSend(Result<AssistantReply> result) => when(
    () => repo.send(
      history: any(named: 'history'),
      text: any(named: 'text'),
      audio: any(named: 'audio'),
      imagePath: any(named: 'imagePath'),
    ),
  ).thenAnswer((_) async => result);

  test('opens with the local greeting and makes no request', () {
    final cubit = AssistantCubit(repo);
    expect(cubit.state.messages, const [ChatMessage.greeting()]);
    expect(cubit.state.typing, isFalse);
    verifyZeroInteractions(repo);
  });

  blocTest<AssistantCubit, AssistantState>(
    'send shows typing, then the reply with its sound match',
    build: () {
      stubSend(const Success(AssistantReply(reply: 'Belt', sound: sound)));
      return AssistantCubit(repo);
    },
    act: (cubit) => cubit.send(text: ' It squeals ', audio: clip),
    expect: () => const [
      AssistantState(messages: [ChatMessage.greeting(), user], typing: true),
      AssistantState(
        messages: [
          ChatMessage.greeting(),
          user,
          ChatMessage(
            id: 2,
            role: ChatRole.assistant,
            text: 'Belt',
            sound: sound,
          ),
        ],
      ),
    ],
    verify: (_) => verify(
      () => repo.send(history: const [], text: 'It squeals', audio: clip),
    ).called(1),
  );

  blocTest<AssistantCubit, AssistantState>(
    'a failed send can be retried',
    build: () {
      stubSend(const Err(NetworkFailure('offline')));
      return AssistantCubit(repo);
    },
    act: (cubit) async {
      await cubit.send(text: 'It squeals', audio: clip);
      stubSend(const Success(AssistantReply(reply: 'Belt')));
      await cubit.retry(1);
    },
    expect: () => [
      const AssistantState(
        messages: [ChatMessage.greeting(), user],
        typing: true,
      ),
      AssistantState(
        messages: [
          const ChatMessage.greeting(),
          user.withFailure(const NetworkFailure('offline')),
        ],
      ),
      const AssistantState(
        messages: [ChatMessage.greeting(), user],
        typing: true,
      ),
      const AssistantState(
        messages: [
          ChatMessage.greeting(),
          user,
          ChatMessage(id: 2, role: ChatRole.assistant, text: 'Belt'),
        ],
      ),
    ],
  );

  test('opening a past chat waits until the pending reply lands', () async {
    final reply = Completer<Result<AssistantReply>>();
    when(
      () => repo.send(
        history: any(named: 'history'),
        text: any(named: 'text'),
        audio: any(named: 'audio'),
        imagePath: any(named: 'imagePath'),
      ),
    ).thenAnswer((_) => reply.future);
    final cubit = AssistantCubit(repo);
    final sending = cubit.send(text: 'It squeals');
    final before = cubit.state;

    await cubit.openSession(
      ChatSession(
        id: 'old',
        updatedAt: DateTime(2026),
        messages: const [ChatMessage(id: 1, role: ChatRole.user, text: 'Old')],
      ),
    );
    expect(cubit.state, before);
    expect(cubit.isOpen('old'), isFalse);

    reply.complete(const Success(AssistantReply(reply: 'Belt')));
    await sending;
    expect(cubit.state.messages.last.text, 'Belt');
  });
}
