import '../../domain/entities/availability.dart';
import '../../domain/entities/mechanic_profile.dart';
import '../../domain/entities/my_request.dart';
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

ServiceVerification _verification(Object? value) => switch (value) {
  'assessed' => ServiceVerification.assessed,
  'pending' => ServiceVerification.pending,
  _ => ServiceVerification.selfReported,
};

MechanicMatch mechanicMatchFromJson(Map<String, dynamic> json) => MechanicMatch(
  id: json['id'] as String,
  name: json['name'] as String,
  neighbourhood: json['neighbourhood'] as String,
  distanceKm: (json['distance_km'] as num).toDouble(),
  availability: availabilityFromJson(
    json['availability'] as Map<String, dynamic>,
  ),
  verification: _verification(json['service_verification']),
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

DateTime? _date(Object? value) =>
    value is String ? DateTime.parse(value) : null;

ProfileService profileServiceFromJson(Map<String, dynamic> json) =>
    ProfileService(
      category: json['category'] as String,
      label: json['label'] as String,
      verification: _verification(json['verification']),
      assessedOn: _date(json['assessed_on']),
    );

MechanicProfile mechanicProfileFromJson(Map<String, dynamic> json) {
  List<ProfileService> list(String key) => (json[key] as List<dynamic>? ?? [])
      .map((e) => profileServiceFromJson(e as Map<String, dynamic>))
      .toList();
  final contact = json['contact'] as Map<String, dynamic>? ?? const {};
  // contact.phone is deliberately ignored: always null for now, and never
  // shown for demo records (D-007).
  return MechanicProfile(
    id: json['id'] as String,
    name: json['name'] as String,
    neighbourhood: json['neighbourhood'] as String,
    serviceRadiusKm: (json['service_radius_km'] as num).toDouble(),
    assessedOn: _date(json['assessed_on']),
    assessedServices: list('assessed_services'),
    otherServices: list('other_services'),
    availability: availabilityFromJson(
      json['availability'] as Map<String, dynamic>,
    ),
    contactMode: contact['mode'] == 'phone'
        ? ContactMode.phone
        : ContactMode.demoDialog,
    isDemo: json['is_demo'] as bool? ?? false,
  );
}

MyRequest myRequestFromJson(Map<String, dynamic> json) => MyRequest(
  id: json['id'] as int,
  mechanicId: json['mechanic_id'] as String,
  mechanicName: json['mechanic_name'] as String? ?? '',
  title: json['title'] as String? ?? '',
  status: switch (json['status']) {
    'accepted' => MyRequestStatus.accepted,
    'declined' => MyRequestStatus.declined,
    'cancelled' => MyRequestStatus.cancelled,
    _ => MyRequestStatus.pending,
  },
  isDemo: json['is_demo'] == true,
  createdAt: DateTime.parse(json['created_at'] as String),
  respondedAt: DateTime.tryParse(json['responded_at'] as String? ?? ''),
  mechanicPhone: json['mechanic_phone'] as String?,
);
