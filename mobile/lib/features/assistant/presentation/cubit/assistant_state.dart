import 'package:equatable/equatable.dart';

import '../../domain/entities/assistant_entities.dart';

/// The conversation, kept in memory only: it is gone when the screen closes.
class AssistantState extends Equatable {
  const AssistantState({
    this.messages = const [ChatMessage.greeting()],
    this.typing = false,
  });

  final List<ChatMessage> messages;

  /// Waiting for the assistant's reply.
  final bool typing;

  @override
  List<Object?> get props => [messages, typing];
}
