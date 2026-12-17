import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../mechanics/domain/entities/geo_point.dart';
import '../../../mechanics/domain/usecases/get_current_location.dart';
import '../../data/assistant_history.dart';
import '../../domain/entities/assistant_entities.dart';
import '../../domain/repositories/assistant_repository.dart';
import 'assistant_state.dart';

/// AutoCare assistant chat. Opens on the chat that was left open (or the
/// greeting); each send shows the typing indicator until the reply lands or
/// the message fails. Chats are saved after every turn and stay open until
/// the driver ends them; ended chats stay in the history.
class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit(this._repository, [this._history, this._getLocation])
    : super(const AssistantState());

  final AssistantRepository _repository;
  final AssistantHistory? _history;

  /// The Find a mechanic screen's location use case (US-09).
  final GetCurrentLocation? _getLocation;
  String? _sessionId;
  int _nextId = 1;

  /// Brings back the chat that was open when the assistant last closed.
  Future<void> resume() async {
    final active = await _history?.active();
    if (active == null || isClosed || state.messages.length > 1) return;
    _show(active);
  }

  /// Without a history (tests), the notice shows every time.
  Future<bool> mediaNoticeAccepted() async =>
      await _history?.mediaNoticeAccepted() ?? false;

  Future<void> acceptMediaNotice() async => _history?.acceptMediaNotice();

  /// Whether [sessionId] is the chat on screen.
  bool isOpen(String sessionId) => sessionId == _sessionId;

  /// Newest first.
  Future<List<ChatSession>> sessions() async =>
      await _history?.all() ?? const [];

  /// Continues an earlier chat from the history.
  Future<void> openSession(ChatSession session) async {
    if (state.typing) return;
    await _history?.setActive(session.id);
    if (!isClosed) _show(session);
  }

  /// Ends this chat: it stays in the history and a new one starts.
  Future<void> endChat() async {
    if (state.typing) return;
    _sessionId = null;
    _nextId = 1;
    await _history?.setActive(null);
    if (!isClosed) emit(const AssistantState());
  }

  Future<void> deleteSession(String id) async {
    await _history?.delete(id);
    if (id == _sessionId && !state.typing) {
      _sessionId = null;
      _nextId = 1;
      if (!isClosed) emit(const AssistantState());
    }
  }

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

  /// After the driver agreed on the consent sheet: gets the phone's position
  /// once and sends their last question again with it. Returns the failure
  /// when location is off, denied or slow, so the page can say so.
  Future<Failure?> useMyLocation() async {
    final getLocation = _getLocation;
    final question = state.messages.reversed
        .where((m) => m.role == ChatRole.user && m.failure == null)
        .firstOrNull;
    if (getLocation == null || state.typing || question == null) return null;
    emit(AssistantState(messages: state.messages, typing: true));
    final result = await getLocation();
    if (isClosed) return null;
    switch (result) {
      case Success(:final value):
        // ponytail: the question's text only; a photo or recording it came
        // with is already in the history as "[photo]" / "[engine sound]".
        await _deliver(
          ChatMessage(
            id: _nextId++,
            role: ChatRole.user,
            text: question.text.isEmpty ? question.historyText : question.text,
            sharedLocation: true,
          ),
          location: value,
        );
        return null;
      case Err(:final failure):
        emit(AssistantState(messages: state.messages));
        return failure;
    }
  }

  void _show(ChatSession session) {
    _sessionId = session.id;
    _nextId = session.messages.fold(0, (top, m) => m.id > top ? m.id : top) + 1;
    emit(
      AssistantState(
        messages: [const ChatMessage.greeting(), ...session.messages],
      ),
    );
  }

  /// Saves the chat, failed messages included so they can be retried after
  /// it reopens, and marks it open.
  Future<void> _save(List<ChatMessage> messages) async {
    final history = _history;
    final kept = [
      for (final m in messages)
        if (m.role != ChatRole.greeting) m,
    ];
    if (history == null || kept.isEmpty) return;
    final now = DateTime.now();
    final id = _sessionId ??= '${now.microsecondsSinceEpoch}';
    await history.save(ChatSession(id: id, updatedAt: now, messages: kept));
    await history.setActive(id);
  }

  /// [location] is used for this request only. A retry of a failed message
  /// goes without it, and the assistant asks again.
  Future<void> _deliver(ChatMessage message, {GeoPoint? location}) async {
    final earlier = [
      for (final m in state.messages)
        if (m.id != message.id) m,
    ];
    final history = [
      for (final m in earlier)
        if (m.role != ChatRole.greeting && m.failure == null)
          HistoryTurn(isUser: m.role == ChatRole.user, text: m.historyText),
    ];
    final sent = [...earlier, message];
    emit(AssistantState(messages: sent, typing: true));
    await _save(sent);

    final result = await _repository.send(
      history: history,
      text: message.text.isEmpty ? null : message.text,
      audio: message.audio,
      imagePath: message.imagePath,
      location: location,
    );
    switch (result) {
      case Success(:final value):
        final messages = [
          ...sent,
          ChatMessage(
            id: _nextId++,
            role: ChatRole.assistant,
            text: value.reply,
            sound: value.sound,
            urgency: value.urgency,
            suggestions: value.suggestions,
            findMechanic: value.findMechanic,
            needsLocation: value.needsLocation,
            mechanics: value.mechanics,
          ),
        ];
        // Saved even if the screen closed meanwhile, so the reply is there
        // when the chat reopens.
        await _save(messages);
        if (!isClosed) emit(AssistantState(messages: messages));
      case Err(:final failure):
        final messages = [
          for (final m in sent) m.id == message.id ? m.withFailure(failure) : m,
        ];
        await _save(messages);
        if (!isClosed) emit(AssistantState(messages: messages));
    }
  }
}
