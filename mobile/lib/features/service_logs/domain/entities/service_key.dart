/// Service types supported by `/api/v1/vehicles/{id}/service-logs` (US-04).
enum ServiceKey {
  engineOilAndFilter(
    wire: 'engine_oil_and_filter',
    tileLabel: 'Oil and filter',
    historyLabel: 'Engine oil and filter',
    isPrimaryTile: true,
  ),
  tyreRotation(
    wire: 'tyre_rotation',
    tileLabel: 'Tyre rotation',
    historyLabel: 'Tyre rotation',
    isPrimaryTile: true,
  ),
  brakeInspection(
    wire: 'brake_inspection',
    tileLabel: 'Brake inspection',
    historyLabel: 'Brake inspection',
    isPrimaryTile: true,
  ),
  cabinAirFilter(
    wire: 'cabin_air_filter',
    tileLabel: 'Cabin air filter',
    historyLabel: 'Cabin air filter',
    isPrimaryTile: true,
  ),
  engineAirFilter(
    wire: 'engine_air_filter',
    tileLabel: 'Engine air filter',
    historyLabel: 'Engine air filter',
    isPrimaryTile: false,
  ),
  brakeFluid(
    wire: 'brake_fluid',
    tileLabel: 'Brake fluid',
    historyLabel: 'Brake fluid',
    isPrimaryTile: false,
  ),
  engineOil(
    wire: 'engine_oil',
    tileLabel: 'Engine oil only',
    historyLabel: 'Engine oil',
    isPrimaryTile: false,
  ),
  other(
    wire: 'other',
    tileLabel: 'Other service',
    historyLabel: 'Other service',
    isPrimaryTile: false,
  );

  const ServiceKey({
    required this.wire,
    required this.tileLabel,
    required this.historyLabel,
    required this.isPrimaryTile,
  });

  final String wire;
  final String tileLabel;
  final String historyLabel;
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
