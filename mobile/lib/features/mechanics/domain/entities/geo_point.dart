import 'package:equatable/equatable.dart';

/// A position from the phone, used once for one search (US-09).
/// Never stored, never put in a route URL.
class GeoPoint extends Equatable {
  const GeoPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  @override
  List<Object?> get props => [lat, lng];
}
