import '../../domain/entities/availability.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/entities/service_category.dart';

// JSON → entity parsing for the mechanics API (docs/api/contract.md).

ServiceCategory serviceCategoryFromJson(Map<String, dynamic> json) =>
    ServiceCategory(
      id: json['id'] as String,
      label: json['label'] as String,
      searchable: json['searchable'] as bool? ?? true,
    );

Availability availabilityFromJson(Map<String, dynamic> json) {
  final reportedAt = json['reported_at'] as String?;
  return Availability(
    status: switch (json['status']) {
      'available' => AvailabilityStatus.available,
      'busy' => AvailabilityStatus.busy,
      'unavailable' => AvailabilityStatus.unavailable,
      _ => AvailabilityStatus.unknown,
    },
    reportedAt: reportedAt == null ? null : DateTime.parse(reportedAt),
  );
}

MechanicMatch mechanicMatchFromJson(Map<String, dynamic> json) => MechanicMatch(
  id: json['id'] as String,
  name: json['name'] as String,
  neighbourhood: json['neighbourhood'] as String,
  distanceKm: (json['distance_km'] as num).toDouble(),
  availability: availabilityFromJson(
    json['availability'] as Map<String, dynamic>,
  ),
  verification: switch (json['service_verification']) {
    'assessed' => ServiceVerification.assessed,
    'pending' => ServiceVerification.pending,
    _ => ServiceVerification.selfReported,
  },
  isDemo: json['is_demo'] as bool? ?? false,
);

SearchResults searchResultsFromJson(Map<String, dynamic> json) {
  List<MechanicMatch> list(String key) => (json[key] as List<dynamic>? ?? [])
      .map((e) => mechanicMatchFromJson(e as Map<String, dynamic>))
      .toList();
  return SearchResults(
    radiusKm: (json['radius_km'] as num).toInt(),
    assessed: list('assessed'),
    notAssessed: list('not_assessed'),
    suggestRadiusKm: (json['suggest_radius_km'] as num?)?.toInt(),
    hiddenUnavailable: (json['hidden_unavailable'] as num?)?.toInt() ?? 0,
    message: json['message'] as String?,
  );
}
