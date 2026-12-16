import 'package:autocare_mobile/core/result/result.dart';
import '../entities/my_listing.dart';

abstract interface class MyListingRepository {
  /// `GET /mechanic/listing`.
  Future<Result<MyListing>> getListing();

  /// `PUT /mechanics/{id}/availability`. Returns when the server recorded it.
  /// Fails with code `listing_paused` (409) if the listing was suspended.
  Future<Result<DateTime>> reportAvailability(
    String mechanicId,
    ReportableAvailability status,
  );
}
