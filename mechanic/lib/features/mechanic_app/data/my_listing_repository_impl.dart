import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import '../domain/entities/my_listing.dart';
import '../domain/repositories/my_listing_repository.dart';
import 'my_listing_remote_datasource.dart';

class MyListingRepositoryImpl implements MyListingRepository {
  const MyListingRepositoryImpl(this._remote);

  final MyListingRemoteDataSource _remote;

  @override
  Future<Result<MyListing>> getListing() => _guard(_remote.fetchListing);

  @override
  Future<Result<DateTime>> reportAvailability(
    String mechanicId,
    ReportableAvailability status,
  ) => _guard(() => _remote.putAvailability(mechanicId, status));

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
