import '../../../../core/result/result.dart';
import '../../../mechanics/domain/entities/geo_point.dart';
import '../entities/assistant_entities.dart';

abstract interface class AssistantRepository {
  /// Sends one message (text, an engine sound and/or a photo) with the
  /// earlier turns as context. 413 and 503 come back as a [ServerFailure]
  /// carrying the status code. [location] is sent only when the driver
  /// chose to share it for this message.
  Future<Result<AssistantReply>> send({
    required List<HistoryTurn> history,
    String? text,
    AudioClip? audio,
    String? imagePath,
    GeoPoint? location,
  });
}
