/// Service types supported by `/api/v1/vehicles/{id}/service-logs` (US-04).
enum ServiceKey {
  engineOilAndFilter(
    wire: 'engine_oil_and_filter',
    isPrimaryTile: true,
  ),
  tyreRotation(
    wire: 'tyre_rotation',
    isPrimaryTile: true,
  ),
  brakeInspection(
    wire: 'brake_inspection',
    isPrimaryTile: true,
  ),
  cabinAirFilter(
    wire: 'cabin_air_filter',
    isPrimaryTile: true,
  ),
  engineAirFilter(
    wire: 'engine_air_filter',
    isPrimaryTile: false,
  ),
  brakeFluid(
    wire: 'brake_fluid',
    isPrimaryTile: false,
  ),
  engineOil(
    wire: 'engine_oil',
    isPrimaryTile: false,
  ),
  other(
    wire: 'other',
    isPrimaryTile: false,
  );

  const ServiceKey({
    required this.wire,
    required this.isPrimaryTile,
  });

  final String wire;
  final bool isPrimaryTile;

  /// Oil services require asking the oil-grade question (`oil_meets_spec`) so
  /// R01 can evaluate the normal oil interval instead of staying `Unknown`.
  bool get isOilService =>
      this == ServiceKey.engineOilAndFilter || this == ServiceKey.engineOil;

  static ServiceKey fromWire(String? value) {
    return ServiceKey.values.firstWhere(
      (k) => k.wire == value,
      orElse: () => ServiceKey.other,
    );
  }
}
