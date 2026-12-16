import 'package:autocare_mobile/core/network/api_client.dart';
import '../domain/entities/job_request.dart';

abstract interface class JobRequestsRemoteDataSource {
  Future<List<JobRequest>> fetchRequests();

  Future<JobRequest> accept(int requestId);

  Future<JobRequest> decline(int requestId, DeclineReason? reason);
}

class JobRequestsRemoteDataSourceImpl implements JobRequestsRemoteDataSource {
  const JobRequestsRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  static const _base = '/api/v1/mechanic/requests';

  @override
  Future<List<JobRequest>> fetchRequests() async {
    final list = await _apiClient.getList(_base, authenticated: true);
    return [
      for (final item in list) jobRequestFromJson(item as Map<String, dynamic>),
    ];
  }

  @override
  Future<JobRequest> accept(int requestId) async {
    final json = await _apiClient.postJson(
      '$_base/$requestId/accept',
      body: const {},
      authenticated: true,
    );
    return jobRequestFromJson(json as Map<String, dynamic>);
  }

  @override
  Future<JobRequest> decline(int requestId, DeclineReason? reason) async {
    final json = await _apiClient.postJson(
      '$_base/$requestId/decline',
      body: {if (reason != null) 'reason': reason.apiName},
      authenticated: true,
    );
    return jobRequestFromJson(json as Map<String, dynamic>);
  }
}

JobRequest jobRequestFromJson(Map<String, dynamic> json) {
  final driver = json['driver'];
  return JobRequest(
    id: json['id'] as int,
    source: json['source'] == 'driver'
        ? RequestSource.driver
        : RequestSource.nkenten,
    title: json['title'] as String? ?? '',
    neighbourhood: json['neighbourhood'] as String? ?? '',
    distanceKm: (json['distance_km'] as num?)?.toDouble(),
    vehicle: _text(json['vehicle']),
    note: _text(json['note']),
    status: switch (json['status']) {
      'accepted' => RequestStatus.accepted,
      'declined' => RequestStatus.declined,
      _ => RequestStatus.pending,
    },
    isDemo: json['is_demo'] == true,
    createdAt: DateTime.parse(json['created_at'] as String),
    respondedAt: json['responded_at'] is String
        ? DateTime.tryParse(json['responded_at'] as String)
        : null,
    driver: driver is Map<String, dynamic>
        ? RequestDriver(
            name: driver['name'] as String? ?? '',
            phone: _text(driver['phone']),
          )
        : null,
  );
}

String? _text(Object? value) {
  final s = (value as String?)?.trim();
  return (s == null || s.isEmpty) ? null : s;
}
