import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';

/// Who a chat bubble belongs to. [greeting] is the local welcome message: it
/// is shown but never sent to the backend.
enum ChatRole { greeting, user, assistant }

/// An engine sound the driver recorded (WAV, 16 kHz mono).
class AudioClip extends Equatable {
  const AudioClip({required this.path, required this.duration});

  final String path;
  final Duration duration;

  @override
  List<Object?> get props => [path, duration];
}

class SoundGuess extends Equatable {
  const SoundGuess({required this.label, required this.confidence});

  final String label;

  /// 0..1.
  final double confidence;

  @override
  List<Object?> get props => [label, confidence];
}

/// What the engine-sound model heard: its best guess plus the runners-up.
class SoundMatch extends Equatable {
  const SoundMatch({
    required this.label,
    required this.confidence,
    this.top = const [],
  });

  final String label;
  final double confidence;
  final List<SoundGuess> top;

  @override
  List<Object?> get props => [label, confidence, top];
}

/// How soon the driver should act, as the assistant judged it. [none] while
/// it is still asking questions.
enum Urgency {
  none,
  safe,
  soon,
  stop;

  static Urgency parse(Object? value) =>
      values.firstWhere((u) => u.name == value, orElse: () => none);
}

class AssistantReply extends Equatable {
  const AssistantReply({
    required this.reply,
    this.urgency = Urgency.none,
    this.suggestions = const [],
    this.findMechanic = false,
    this.sound,
  });

  /// Plain text with `**bold**` and `- ` list lines.
  final String reply;
  final Urgency urgency;

  /// Short answers the driver can tap (at most 3).
  final List<String> suggestions;

  /// Offer a button to the Mechanics tab.
  final bool findMechanic;
  final SoundMatch? sound;

  @override
  List<Object?> get props => [reply, urgency, suggestions, findMechanic, sound];
}

/// One earlier turn, sent as context with the next message.
class HistoryTurn extends Equatable {
  const HistoryTurn({required this.isUser, required this.text});

  final bool isUser;
  final String text;

  @override
  List<Object?> get props => [isUser, text];
}

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.role,
    this.text = '',
    this.audio,
    this.imagePath,
    this.sound,
    this.urgency = Urgency.none,
    this.suggestions = const [],
    this.findMechanic = false,
    this.failure,
  });

  const ChatMessage.greeting() : this(id: 0, role: ChatRole.greeting);

  final int id;
  final ChatRole role;
  final String text;
  final AudioClip? audio;
  final String? imagePath;

  /// Assistant replies only.
  final SoundMatch? sound;
  final Urgency urgency;
  final List<String> suggestions;
  final bool findMechanic;

  /// Set on a user message that could not be sent; it can be retried.
  final Failure? failure;

  /// The text the backend sees for this turn in `history`. Attachments are
  /// named so a reply like "that knocking sound" still makes sense later.
  String get historyText => [
    if (text.isNotEmpty) text,
    if (audio != null) '[engine sound recording]',
    if (imagePath != null) '[photo]',
  ].join(' ');

  ChatMessage withFailure(Failure? failure) => ChatMessage(
    id: id,
    role: role,
    text: text,
    audio: audio,
    imagePath: imagePath,
    sound: sound,
    urgency: urgency,
    suggestions: suggestions,
    findMechanic: findMechanic,
    failure: failure,
  );

  @override
  List<Object?> get props => [
    id,
    role,
    text,
    audio,
    imagePath,
    sound,
    urgency,
    suggestions,
    findMechanic,
    failure,
  ];
}

/// A saved conversation. The greeting is not stored; it is shown on open.
class ChatSession extends Equatable {
  const ChatSession({
    required this.id,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final DateTime updatedAt;
  final List<ChatMessage> messages;

  /// The driver's first words, or what they sent instead.
  ChatMessage? get opening =>
      messages.where((m) => m.role == ChatRole.user).firstOrNull;

  /// The latest verdict, for the history list.
  Urgency get urgency => messages.reversed
      .map((m) => m.urgency)
      .firstWhere((u) => u != Urgency.none, orElse: () => Urgency.none);

  @override
  List<Object?> get props => [id, updatedAt, messages];
}
