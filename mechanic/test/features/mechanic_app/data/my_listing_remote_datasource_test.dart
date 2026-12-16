import 'dart:convert';

import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mechanic/features/mechanic_app/data/my_listing_remote_datasource.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/my_listing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('parses My listing as in the contract', () {
    final parsed = myListingFromJson({
      'id': 'M12',
      'name': 'DEMO - Kojo Auto Works',
      'neighbourhood': 'Osu',
      'service_radius_km': 10.0,
      'services': [
        {
          'category': 'brake_service',
          'label': 'Brake service',
          'verification': 'assessed',
        },
        {
          'category': 'diagnostics',
          'label': 'Diagnostics',
          'verification': 'self_reported',
        },
      ],
      'availability': {
        'status': 'unknown',
        'reported_status': 'busy',
        'reported_at': '2026-12-14T08:00:00Z',
      },
      'paused': true,
      'paused_reason': '  Complaint under review  ',
      'is_demo': true,
      'published': false,
    });

    expect(parsed.id, 'M12');
    expect(parsed.published, isFalse);
    expect(parsed.services, hasLength(2));
    expect(parsed.hasAssessedService, isTrue);
    expect(parsed.reportedStatus, ReportableAvailability.busy);
    expect(parsed.reportedAt, DateTime.utc(2026, 12, 14, 8));
    expect(parsed.paused, isTrue);
    expect(parsed.pausedReason, 'Complaint under review');
    expect(parsed.isDemo, isTrue);
  });

  test('a listing never reported and with a blank reason reads as null', () {
    final parsed = myListingFromJson({
      'id': 'M13',
      'name': 'Kojo Auto Works',
      'services': [],
      'availability': {
        'status': 'unknown',
        'reported_status': null,
        'reported_at': null,
      },
      'paused': false,
      'paused_reason': ' ',
    });
    expect(parsed.reportedStatus, isNull);
    expect(parsed.reportedAt, isNull);
    expect(parsed.pausedReason, isNull);
    expect(parsed.hasAssessedService, isFalse);
    // An older server without `published` doesn't hide the listing.
    expect(parsed.published, isTrue);
  });

  test('reports availability with PUT and a bearer token', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(
        jsonEncode({
          'status': 'busy',
          'reported_status': 'busy',
          'reported_at': '2026-12-14T09:00:00Z',
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final source = MyListingRemoteDataSourceImpl(
      ApiClient(
        client: client,
        baseUrl: 'http://api.test',
        tokenProvider: () async => 'tok',
      ),
    );

    final at = await source.putAvailability('M12', ReportableAvailability.busy);

    expect(sent.method, 'PUT');
    expect(sent.url.path, '/api/v1/mechanics/M12/availability');
    expect(sent.headers['Authorization'], 'Bearer tok');
    expect(jsonDecode(sent.body), {'status': 'busy'});
    expect(at, DateTime.utc(2026, 12, 14, 9));
  });
}
