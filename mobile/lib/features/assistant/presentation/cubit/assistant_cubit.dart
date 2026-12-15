import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/assistant_entities.dart';
import '../../domain/repositories/assistant_repository.dart';
import 'assistant_state.dart';

/// AutoCare assistant chat. Opens with the local greeting; each send shows
/// the typing indicator until the reply lands or the message fails.
class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit(this._repository) : super(const AssistantState());

  final AssistantRepository _repository;
  int _nextId = 1;

  Future<void> send({String text = '', AudioClip? audio, String? imagePath}) {
    final trimmed = text.trim();
    if (state.typing ||
        (trimmed.isEmpty && audio == null && imagePath == null)) {
      return Future.value();
    }
    return _deliver(
      ChatMessage(
        id: _nextId++,
        role: ChatRole.user,
        text: trimmed,
        audio: audio,
        imagePath: imagePath,
      ),
    );
  }

  /// Sends a failed message again. It moves to the end of the chat.
  Future<void> retry(int messageId) {
    final failed = state.messages.where(
      (m) => m.id == messageId && m.failure != null,
    );
    if (state.typing || failed.isEmpty) return Future.value();
    return _deliver(failed.first.withFailure(null));
  }

  Future<void> _deliver(ChatMessage message) async {
    final earlier = [
      for (final m in state.messages)
        if (m.id != message.id) m,
    ];
    final history = [
      for (final m in earlier)
        if (m.role != ChatRole.greeting && m.failure == null)
          HistoryTurn(isUser: m.role == ChatRole.user, text: m.historyText),
    ];
    emit(AssistantState(messages: [...earlier, message], typing: true));

    final result = await _repository.send(
      history: history,
      text: message.text.isEmpty ? null : message.text,
      audio: message.audio,
      imagePath: message.imagePath,
    );
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(
          AssistantState(
            messages: [
              ...state.messages,
              ChatMessage(
                id: _nextId++,
                role: ChatRole.assistant,
                text: value.reply,
                sound: value.sound,
              ),
            ],
          ),
        );
      case Err(:final failure):
        emit(
          AssistantState(
            messages: [
              for (final m in state.messages)
                m.id == message.id ? m.withFailure(failure) : m,
            ],
          ),
        );
    }
  }
}
