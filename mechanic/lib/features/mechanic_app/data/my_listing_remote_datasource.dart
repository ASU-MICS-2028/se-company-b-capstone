import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import '../domain/entities/my_listing.dart';

abstract interface class MyListingRemoteDataSource {
  Future<MyListing> fetchListing();

  Future<DateTime> putAvailability(
    String mechanicId,
    ReportableAvailability status,
  );
}

class MyListingRemoteDataSourceImpl implements MyListingRemoteDataSource {
  const MyListingRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<MyListing> fetchListing() async {
    final json = await _apiClient.getJson(
      '/api/v1/mechanic/listing',
      authenticated: true,
    );
    return myListingFromJson(json);
  }

  @override
  Future<DateTime> putAvailability(
    String mechanicId,
    ReportableAvailability status,
  ) async {
    final json = await _apiClient.putJson(
      '/api/v1/mechanics/${Uri.encodeComponent(mechanicId)}/availability',
      body: {'status': status.name},
      authenticated: true,
    );
    final at = DateTime.tryParse('${json['reported_at']}');
    if (at == null) {
      throw const ApiException(
        statusCode: 500,
        code: 'invalid_response',
        message: 'Unexpected response from server', // l10n-ignore
      );
    }
    return at;
  }
}

MyListing myListingFromJson(Map<String, dynamic> json) {
  final availability = json['availability'] as Map<String, dynamic>? ?? {};
  final reportedAt = availability['reported_at'];
  final reason = (json['paused_reason'] as String?)?.trim();
  return MyListing(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    neighbourhood: json['neighbourhood'] as String? ?? '',
    services: [
      for (final s in json['services'] as List<dynamic>? ?? const [])
        _serviceFromJson(s as Map<String, dynamic>),
    ],
    reportedStatus: _reportable(availability['reported_status']),
    reportedAt: reportedAt is String ? DateTime.tryParse(reportedAt) : null,
    paused: json['paused'] == true,
    pausedReason: (reason == null || reason.isEmpty) ? null : reason,
    isDemo: json['is_demo'] == true,
    // Missing means published: only an explicit false hides the listing.
    published: json['published'] != false,
  );
}

ListingService _serviceFromJson(Map<String, dynamic> json) => ListingService(
  category: json['category'] as String? ?? '',
  label: json['label'] as String? ?? '',
  verification: switch (json['verification']) {
    'assessed' => ServiceVerification.assessed,
    'pending' => ServiceVerification.pending,
    _ => ServiceVerification.selfReported,
  },
);

ReportableAvailability? _reportable(Object? value) => switch (value) {
  'available' => ReportableAvailability.available,
  'busy' => ReportableAvailability.busy,
  'unavailable' => ReportableAvailability.unavailable,
  _ => null,
};
