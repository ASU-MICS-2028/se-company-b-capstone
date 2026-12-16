import 'package:autocare_mobile/core/result/result.dart';
import '../entities/job_request.dart';

abstract interface class JobRequestsRepository {
  /// Pending and accepted requests, newest first (declined ones are left out).
  Future<Result<List<JobRequest>>> getRequests();

  /// Returns the request with the driver filled in.
  Future<Result<JobRequest>> accept(int requestId);

  Future<Result<JobRequest>> decline(int requestId, DeclineReason? reason);
}
