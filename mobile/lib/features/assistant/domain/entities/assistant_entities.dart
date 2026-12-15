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

class AssistantReply extends Equatable {
  const AssistantReply({required this.reply, this.sound});

  final String reply;
  final SoundMatch? sound;

  @override
  List<Object?> get props => [reply, sound];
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
    failure: failure,
  );

  @override
  List<Object?> get props => [id, role, text, audio, imagePath, sound, failure];
}
