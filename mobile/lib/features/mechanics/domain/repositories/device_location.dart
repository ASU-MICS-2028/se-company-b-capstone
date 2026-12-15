import '../../../../core/result/result.dart';
import '../entities/geo_point.dart';

/// The phone's position. Implementations ask for permission first and fail
/// with a [LocationFailure] when location is off, denied or slow.
abstract interface class DeviceLocation {
  Future<Result<GeoPoint>> current();
}
