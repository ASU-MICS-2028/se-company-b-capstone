import 'dart:async';
import 'dart:io';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/assistant/data/assistant_history.dart';
import 'package:autocare_mobile/features/assistant/domain/entities/assistant_entities.dart';
import 'package:autocare_mobile/features/assistant/domain/repositories/assistant_repository.dart';
import 'package:autocare_mobile/features/assistant/presentation/cubit/assistant_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRepo extends Mock implements AssistantRepository {}

void main() {
  late _MockRepo repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockRepo();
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
          reply: 'Likely a **belt**',
          urgency: Urgency.soon,
          suggestions: ['Only when cold'],
          findMechanic: true,
          sound: SoundMatch(
            label: 'belt_squeal',
            confidence: 0.8,
            top: [SoundGuess(label: 'belt_squeal', confidence: 0.8)],
          ),
        ),
      ),
    );
  });

  List<String> texts(AssistantCubit c) => [
    for (final m in c.state.messages) m.text,
  ];

  test('the open chat comes back after the screen closes, every field '
      'intact', () async {
    final first = AssistantCubit(repo, AssistantHistory('7'));
    await first.send(
      text: 'It squeals',
      audio: const AudioClip(path: '/e.wav', duration: Duration(seconds: 4)),
    );
    final before = first.state.messages;
    await first.close();

    final again = AssistantCubit(repo, AssistantHistory('7'));
    await again.resume();
    expect(again.state.messages, before);
    expect(again.state.messages.last.urgency, Urgency.soon);
    expect(again.state.messages.last.sound?.label, 'belt_squeal');

    // New messages continue the same chat, with ids that don't clash.
    await again.send(text: 'Only when cold');
    final ids = again.state.messages.map((m) => m.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(await again.sessions(), hasLength(1));
  });

  test('ending a chat keeps it in history and starts fresh; it can be '
      'continued later', () async {
    final cubit = AssistantCubit(repo, AssistantHistory('7'));
    await cubit.send(text: 'It squeals');
    await cubit.endChat();
    expect(cubit.state.messages, hasLength(1)); // greeting only

    final reopened = AssistantCubit(repo, AssistantHistory('7'));
    await reopened.resume();
    expect(reopened.state.messages, hasLength(1));

    final past = await reopened.sessions();
    expect(past.single.opening?.text, 'It squeals');
    expect(past.single.urgency, Urgency.soon);
    await reopened.openSession(past.single);
    expect(texts(reopened), ['', 'It squeals', 'Likely a **belt**']);
    expect(reopened.isOpen(past.single.id), isTrue);
  });

  test('a reply that lands after the screen closed is still saved', () async {
    final reply = Completer<Result<AssistantReply>>();
    when(
      () => repo.send(
        history: any(named: 'history'),
        text: any(named: 'text'),
        audio: any(named: 'audio'),
        imagePath: any(named: 'imagePath'),
      ),
    ).thenAnswer((_) => reply.future);
    final first = AssistantCubit(repo, AssistantHistory('7'));
    final sending = first.send(text: 'It squeals');
    await first.close();
    reply.complete(const Success(AssistantReply(reply: 'Belt')));
    await sending;

    final again = AssistantCubit(repo, AssistantHistory('7'));
    await again.resume();
    expect(texts(again), ['', 'It squeals', 'Belt']);
  });

  test('a failed send is saved with its reason and can be retried after '
      'the chat reopens', () async {
    void stubSend(Result<AssistantReply> result) => when(
      () => repo.send(
        history: any(named: 'history'),
        text: any(named: 'text'),
        audio: any(named: 'audio'),
        imagePath: any(named: 'imagePath'),
      ),
    ).thenAnswer((_) async => result);

    stubSend(
      const Err(
        ServerFailure('busy', code: 'assistant_unavailable', statusCode: 503),
      ),
    );
    final first = AssistantCubit(repo, AssistantHistory('7'));
    await first.send(text: 'It squeals');
    await first.close();

    final again = AssistantCubit(repo, AssistantHistory('7'));
    await again.resume();
    expect(
      again.state.messages.last.failure,
      const ServerFailure(
        'busy',
        code: 'assistant_unavailable',
        statusCode: 503,
      ),
    );

    stubSend(const Err(NetworkFailure('offline')));
    await again.retry(1);
    final third = AssistantCubit(repo, AssistantHistory('7'));
    await third.resume();
    expect(third.state.messages.last.failure, const NetworkFailure('offline'));

    stubSend(const Success(AssistantReply(reply: 'Belt')));
    await third.retry(1);
    expect(texts(third), ['', 'It squeals', 'Belt']);
    expect(third.state.messages.every((m) => m.failure == null), isTrue);
    final saved = (await third.sessions()).single.messages;
    expect(saved.map((m) => m.text), ['It squeals', 'Belt']);
  });

  test('deleting the open chat clears the screen', () async {
    final cubit = AssistantCubit(repo, AssistantHistory('7'));
    await cubit.send(text: 'It squeals');
    final id = (await cubit.sessions()).single.id;
    await cubit.deleteSession(id);
    expect(await cubit.sessions(), isEmpty);
    expect(cubit.state.messages, hasLength(1));
  });

  test('deleting a chat deletes its recordings and photos', () async {
    final dir = Directory.systemTemp.createTempSync('assistant_files');
    addTearDown(() => dir.deleteSync(recursive: true));
    final wav = File('${dir.path}/a.wav')..writeAsBytesSync([1]);
    final jpg = File('${dir.path}/b.jpg')..writeAsBytesSync([2]);
    final other = File('${dir.path}/c.jpg')..writeAsBytesSync([3]);
    final history = AssistantHistory('7');
    ChatSession chat(String id, List<ChatMessage> messages) =>
        ChatSession(id: id, updatedAt: DateTime(2026), messages: messages);
    await history.save(
      chat('keep', [
        ChatMessage(id: 1, role: ChatRole.user, imagePath: other.path),
      ]),
    );
    await history.save(
      chat('gone', [
        ChatMessage(
          id: 1,
          role: ChatRole.user,
          audio: AudioClip(path: wav.path, duration: Duration.zero),
        ),
        ChatMessage(id: 2, role: ChatRole.user, imagePath: jpg.path),
        // Already cleared: deleting still works.
        ChatMessage(id: 3, role: ChatRole.user, imagePath: '${dir.path}/x'),
      ]),
    );

    await history.delete('gone');
    expect(wav.existsSync(), isFalse);
    expect(jpg.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
    expect((await history.all()).single.id, 'keep');
  });

  test('each signed-in user sees only their own chats', () async {
    await AssistantCubit(repo, AssistantHistory('7')).send(text: 'Mine');
    final other = AssistantCubit(repo, AssistantHistory('8'));
    await other.resume();
    expect(await other.sessions(), isEmpty);
    expect(other.state.messages, hasLength(1));
  });
}
