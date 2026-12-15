import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_enums.dart';
import '../../domain/utils/odometer_validator.dart';

/// `53 000 km`, or a translated "Odometer not set".
String vehicleOdometerLabel(AppLocalizations l10n, VehicleEntity vehicle) {
  final km = vehicle.latestOdometerKm;
  if (km == null) return l10n.vehicleOdometerNotSet;
  return '${OdometerValidator.formatKm(km)} km';
}

/// Garage card subtitle: `Petrol sedan · 53 000 km`.
String vehicleHomeSubtitle(AppLocalizations l10n, VehicleEntity vehicle) =>
    '${vehicleTypeLabel(l10n, vehicle.powertrain, vehicle.bodyStyle)}'
    ' · ${vehicleOdometerLabel(l10n, vehicle)}';

/// Car details subtitle: `Petrol sedan · US · 53 000 km`.
String vehicleDetailSubtitle(AppLocalizations l10n, VehicleEntity vehicle) => [
  vehicleTypeLabel(l10n, vehicle.powertrain, vehicle.bodyStyle),
  if (vehicle.sourceMarket != SourceMarket.unknown)
    vehicle.sourceMarket.apiValue,
  vehicleOdometerLabel(l10n, vehicle),
].join(' · ');
