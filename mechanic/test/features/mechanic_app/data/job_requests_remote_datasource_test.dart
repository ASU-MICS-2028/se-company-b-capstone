import 'dart:convert';

import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mechanic/features/mechanic_app/data/job_requests_remote_datasource.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/job_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _pending = {
  'id': 12,
  'source': 'nkenten',
  'title': "Car won't start",
  'neighbourhood': 'Osu',
  'distance_km': 0.6,
  'vehicle': 'Toyota Corolla 2025',
  'note': 'Parked outside the Osu Castle gate.',
  'status': 'pending',
  'is_demo': true,
  'created_at': '2026-12-15T09:48:00Z',
  'responded_at': null,
  'driver': null,
};

const _accepted = {
  'id': 11,
  'source': 'driver',
  'title': 'Flat tyre',
  'neighbourhood': 'Labone',
  'distance_km': 1.7,
  'vehicle': null,
  'note': null,
  'status': 'accepted',
  'is_demo': false,
  'created_at': '2026-12-15T09:40:00Z',
  'responded_at': '2026-12-15T09:44:00Z',
  'driver': {'name': 'Ama', 'phone': '+233200000000'},
};

void main() {
  test('parses a pending request as in the contract', () {
    final r = jobRequestFromJson(_pending);
    expect(r.id, 12);
    expect(r.source, RequestSource.nkenten);
    expect(r.title, "Car won't start");
    expect(r.neighbourhood, 'Osu');
    expect(r.distanceKm, 0.6);
    expect(r.vehicle, 'Toyota Corolla 2025');
    expect(r.note, 'Parked outside the Osu Castle gate.');
    expect(r.status, RequestStatus.pending);
    expect(r.isDemo, isTrue);
    expect(r.createdAt, DateTime.utc(2026, 12, 15, 9, 48));
    expect(r.respondedAt, isNull);
    expect(r.driver, isNull);
  });

  test('parses an accepted request with the driver and empty fields', () {
    final r = jobRequestFromJson(_accepted);
    expect(r.source, RequestSource.driver);
    expect(r.status, RequestStatus.accepted);
    expect(r.vehicle, isNull);
    expect(r.note, isNull);
    expect(r.respondedAt, DateTime.utc(2026, 12, 15, 9, 44));
    expect(r.driver, const RequestDriver(name: 'Ama', phone: '+233200000000'));
  });

  test('treats blank text as missing', () {
    final r = jobRequestFromJson({..._pending, 'vehicle': '  ', 'note': ''});
    expect(r.vehicle, isNull);
    expect(r.note, isNull);
  });

  group('API calls', () {
    late List<http.Request> sent;

    JobRequestsRemoteDataSource source(Object body) {
      sent = [];
      final client = MockClient((request) async {
        sent.add(request);
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      return JobRequestsRemoteDataSourceImpl(
        ApiClient(
          baseUrl: 'https://api.test',
          client: client,
          tokenProvider: () async => 'tok',
        ),
      );
    }

    test('lists my requests', () async {
      final list = await source([_pending, _accepted]).fetchRequests();
      expect(list.map((r) => r.id), [12, 11]);
      expect(sent.single.method, 'GET');
      expect(sent.single.url.path, '/api/v1/mechanic/requests');
      expect(sent.single.headers['Authorization'], 'Bearer tok');
    });

    test('accepts a request', () async {
      final r = await source(_accepted).accept(11);
      expect(r.status, RequestStatus.accepted);
      expect(sent.single.method, 'POST');
      expect(sent.single.url.path, '/api/v1/mechanic/requests/11/accept');
    });

    test('declines with a reason, or with an empty body', () async {
      final ds = source({..._pending, 'status': 'declined'});
      await ds.decline(12, DeclineReason.busy);
      expect(sent.single.url.path, '/api/v1/mechanic/requests/12/decline');
      expect(jsonDecode(sent.single.body), {'reason': 'busy'});

      final ds2 = source({..._pending, 'status': 'declined'});
      await ds2.decline(12, null);
      expect(jsonDecode(sent.single.body), <String, dynamic>{});
    });

    test('sends the contract names for decline reasons', () {
      expect(DeclineReason.tooFar.apiName, 'too_far');
      expect(DeclineReason.busy.apiName, 'busy');
      expect(DeclineReason.notMyJob.apiName, 'not_my_job');
    });

    test('rejects a list that is not a list', () async {
      expect(source({'oops': 1}).fetchRequests(), throwsA(isA<ApiException>()));
    });
  });
}
