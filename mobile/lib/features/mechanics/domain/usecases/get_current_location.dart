import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/geo_point.dart';
import '../repositories/device_location.dart';

/// F2: only called after the driver taps "Use my location" (US-09, FR-09).
class GetCurrentLocation implements UseCase<GeoPoint, NoParams> {
  const GetCurrentLocation(this._location);

  final DeviceLocation _location;

  @override
  Future<Result<GeoPoint>> call([NoParams params = const NoParams()]) =>
      _location.current();
}
