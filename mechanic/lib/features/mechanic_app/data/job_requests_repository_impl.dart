import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import '../domain/entities/job_request.dart';
import '../domain/repositories/job_requests_repository.dart';
import 'job_requests_remote_datasource.dart';

class JobRequestsRepositoryImpl implements JobRequestsRepository {
  const JobRequestsRepositoryImpl(this._remote);

  final JobRequestsRemoteDataSource _remote;

  @override
  Future<Result<List<JobRequest>>> getRequests() =>
      _guard(_remote.fetchRequests);

  @override
  Future<Result<JobRequest>> accept(int requestId) =>
      _guard(() => _remote.accept(requestId));

  @override
  Future<Result<JobRequest>> decline(int requestId, DeclineReason? reason) =>
      _guard(() => _remote.decline(requestId, reason));

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      if (e.statusCode == 422) {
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
