import '../../../../core/result/result.dart';
import '../entities/assistant_entities.dart';

abstract interface class AssistantRepository {
  /// Sends one message (text, an engine sound and/or a photo) with the
  /// earlier turns as context. 413 and 503 come back as a [ServerFailure]
  /// carrying the status code.
  Future<Result<AssistantReply>> send({
    required List<HistoryTurn> history,
    String? text,
    AudioClip? audio,
    String? imagePath,
  });
}
