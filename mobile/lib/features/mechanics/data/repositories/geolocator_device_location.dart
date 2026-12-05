import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/repositories/device_location.dart';

/// [DeviceLocation] on the phone, via the geolocator plugin.
///
/// Asks for "approximate" location only: matching needs about a kilometre,
/// not the driver's exact spot.
class GeolocatorDeviceLocation implements DeviceLocation {
  const GeolocatorDeviceLocation();

  static const _typeInstead = 'Type your neighbourhood instead.';

  @override
  Future<Result<GeoPoint>> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const Err(
          LocationFailure(
            'Location is turned off on your phone. $_typeInstead',
            code: 'location_off',
          ),
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
          return const Err(
            LocationFailure(
              'Nkenten can\'t use your location. $_typeInstead',
              code: 'location_denied',
            ),
          );
        case LocationPermission.deniedForever:
          return const Err(
            LocationFailure(
              'Location is blocked for Nkenten in your phone settings. '
              '$_typeInstead',
              code: 'location_blocked',
            ),
          );
        case LocationPermission.whileInUse ||
            LocationPermission.always ||
            LocationPermission.unableToDetermine:
          break;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return Success(GeoPoint(position.latitude, position.longitude));
    } on TimeoutException {
      return const Err(
        LocationFailure(
          'We couldn\'t find your location. $_typeInstead',
          code: 'location_timeout',
        ),
      );
    } on Exception {
      return const Err(
        LocationFailure(
          'We couldn\'t find your location. $_typeInstead',
          code: 'location_error',
        ),
      );
    }
  }
}
