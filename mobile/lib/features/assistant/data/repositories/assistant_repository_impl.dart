import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../mechanics/domain/entities/geo_point.dart';
import '../../domain/entities/assistant_entities.dart';
import '../../domain/repositories/assistant_repository.dart';
import '../datasources/assistant_remote_datasource.dart';

class AssistantRepositoryImpl implements AssistantRepository {
  const AssistantRepositoryImpl(this._remote);

  final AssistantRemoteDataSource _remote;

  @override
  Future<Result<AssistantReply>> send({
    required List<HistoryTurn> history,
    String? text,
    AudioClip? audio,
    String? imagePath,
    GeoPoint? location,
  }) async {
    try {
      return Success(
        await _remote.send(
          history: history,
          text: text,
          audio: audio,
          imagePath: imagePath,
          location: location,
        ),
      );
    } on FileSystemException catch (e) {
      // The recording or photo was cleared from the cache before sending.
      return Err(ValidationFailure(e.message, code: 'attachment_missing'));
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      if (e.statusCode == 400 || e.statusCode == 422) {
        return Err(
          ValidationFailure(e.message, code: e.code, details: e.details),
        );
      }
      return Err(
        ServerFailure(e.message, code: e.code, statusCode: e.statusCode),
      );
    }
  }
}
