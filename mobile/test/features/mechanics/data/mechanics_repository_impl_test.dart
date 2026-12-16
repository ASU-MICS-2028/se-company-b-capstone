import 'dart:convert';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/mechanics/data/datasources/mechanics_remote_datasource.dart';
import 'package:autocare_mobile/features/mechanics/data/repositories/mechanics_repository_impl.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/geo_point.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_query.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_category.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fixtures.dart';

/// Runs the real data layer (ApiClient → datasource → repository) against a fake server.
MechanicsRepositoryImpl repositoryFor(
  Future<http.Response> Function(http.Request) handler,
) => MechanicsRepositoryImpl(
  MechanicsRemoteDataSourceImpl(
    ApiClient(client: MockClient(handler), baseUrl: 'http://api.test'),
  ),
);

void main() {
  const query = SearchQuery(serviceId: 'brake_service', neighbourhood: 'Osu');

  test('parses service categories, including unsearchable ones', () async {
    final repo = repositoryFor(
      (_) async => http.Response(
        jsonEncode([
          {'id': 'brake_service', 'label': 'Brake service', 'searchable': true},
          {
            'id': 'ev_high_voltage',
            'label': 'EV high-voltage',
            'searchable': false,
          },
        ]),
        200,
      ),
    );

    final result = await repo.getServiceCategories();

    expect((result as Success<List<ServiceCategory>>).value, [
      brakes,
      evHighVoltage,
    ]);
  });

  test('parses neighbourhood names', () async {
    final repo = repositoryFor(
      (_) async => http.Response(
        jsonEncode([
          {'name': 'Osu'},
          {'name': 'Labone'},
        ]),
        200,
      ),
    );

    final result = await repo.getNeighbourhoods();

    expect((result as Success<List<String>>).value, ['Osu', 'Labone']);
  });

  test(
    'sends service, neighbourhood and radius, and parses the contract example',
    () async {
      late Uri requested;
      final repo = repositoryFor((request) async {
        requested = request.url;
        return http.Response(jsonEncode(searchJson), 200);
      });

      final result = await repo.search(query.copyWith(radiusKm: 20));

      expect(requested.path, '/api/v1/mechanics/search');
      expect(requested.queryParameters, {
        'service': 'brake_service',
        'neighbourhood': 'Osu',
        'radius_km': '20',
      });
      final results = (result as Success<SearchResults>).value;
      expect(results.radiusKm, 10);
      expect(results.hiddenUnavailable, 1);
      expect(
        results.notAssessed.single.verification,
        ServiceVerification.pending,
      );
      expect(
        results.assessed.single.verification,
        ServiceVerification.assessed,
      );
      expect(
        results.assessed.single,
        match(reportedAt: DateTime.utc(2026, 11, 23, 6)),
      );
      expect(
        results.assessed.single.availability.status,
        AvailabilityStatus.available,
      );
    },
  );

  test(
    'a 400 domain error becomes a ValidationFailure with its code',
    () async {
      final repo = repositoryFor(
        (_) async => http.Response(
          jsonEncode({
            'error': {
              'code': 'unknown_neighbourhood',
              'message': 'Neighbourhood not supported',
              'details': {
                'suggestions': ['Osu', 'Labone'],
              },
            },
          }),
          400,
        ),
      );

      final result = await repo.search(query);

      final failure = (result as Err<SearchResults>).failure;
      expect(failure, isA<ValidationFailure>());
      expect(failure.code, 'unknown_neighbourhood');
    },
  );

  test(
    'asks for unavailable mechanics only when the driver chose to',
    () async {
      final requested = <Uri>[];
      final repo = repositoryFor((request) async {
        requested.add(request.url);
        return http.Response(jsonEncode(searchJson), 200);
      });

      await repo.search(query);
      await repo.search(query.copyWith(includeUnavailable: true));

      expect(
        requested[0].queryParameters.containsKey('include_unavailable'),
        isFalse,
      );
      expect(requested[1].queryParameters['include_unavailable'], 'true');
    },
  );

  test('no connection becomes a NetworkFailure', () async {
    final repo = repositoryFor(
      (_) async => throw http.ClientException('offline'),
    );

    final result = await repo.search(query);

    expect((result as Err<SearchResults>).failure, isA<NetworkFailure>());
  });

  test(
    'fetches a profile and keeps assessed and self-reported apart',
    () async {
      late Uri requested;
      final repo = repositoryFor((request) async {
        requested = request.url;
        return http.Response(jsonEncode(profileJson), 200);
      });

      final result = await repo.getProfile('M01');

      expect(requested.path, '/api/v1/mechanics/M01');
      final p = (result as Success<MechanicProfile>).value;
      expect(p.name, 'DEMO - Kojo Auto Works');
      expect(p.serviceRadiusKm, 10);
      expect(p.assessedOn, DateTime.parse('2026-11-15'));
      expect(p.assessedServices.map((s) => s.label), ['Brake service']);
      expect(
        p.assessedServices.single.verification,
        ServiceVerification.assessed,
      );
      expect(p.otherServices.map((s) => (s.label, s.verification)), [
        ('Diagnostics', ServiceVerification.selfReported),
        ('Electrical', ServiceVerification.pending),
      ]);
      expect(p.otherServices.every((s) => s.assessedOn == null), isTrue);
      expect(p.availability.reportedAt, DateTime.utc(2026, 11, 23, 6));
      expect(p.contactMode, ContactMode.demoDialog);
      expect(p.isDemo, isTrue);
      expect(p.usesDemoContact, isTrue);
    },
  );

  test('a hidden or missing listing (404) is a ServerFailure 404', () async {
    final repo = repositoryFor(
      (_) async => http.Response(
        jsonEncode({
          'error': {
            'code': 'not_found',
            'message': "This mechanic isn't available",
            'details': null,
          },
        }),
        404,
      ),
    );

    final result = await repo.getProfile('M99');

    final failure = (result as Err<MechanicProfile>).failure;
    expect(failure, isA<ServerFailure>());
    expect((failure as ServerFailure).statusCode, 404);
    expect(failure.code, 'not_found');
  });

  test(
    'a location search sends rounded lat/lng and no neighbourhood',
    () async {
      late Uri requested;
      final repo = repositoryFor((request) async {
        requested = request.url;
        return http.Response(jsonEncode(searchJson), 200);
      });

      await repo.search(
        const SearchQuery(
          serviceId: 'brake_service',
          neighbourhood: '',
          location: GeoPoint(5.55612345, -0.18234567),
        ),
      );

      expect(requested.queryParameters, {
        'service': 'brake_service',
        'lat': '5.556',
        'lng': '-0.182',
        'radius_km': '10',
      });
    },
  );

  group('F11 · Send request (#216)', () {
    test('posts the service and the searched neighbourhood', () async {
      late http.Request sent;
      final repo = repositoryFor((request) async {
        sent = request;
        return http.Response(jsonEncode({'id': 1, 'status': 'pending'}), 201);
      });

      final result = await repo.requestService(
        const ServiceRequest(
          mechanicId: 'M01',
          serviceId: 'brake_service',
          neighbourhood: 'Osu',
        ),
      );

      expect(result, isA<Success<void>>());
      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/mechanics/M01/requests');
      expect(jsonDecode(sent.body), {
        'service': 'brake_service',
        'neighbourhood': 'Osu',
      });
    });

    test('a near-me search sends no neighbourhood', () async {
      late http.Request sent;
      final repo = repositoryFor((request) async {
        sent = request;
        return http.Response(jsonEncode({'id': 1}), 201);
      });

      await repo.requestService(
        const ServiceRequest(mechanicId: 'M01', serviceId: 'brake_service'),
      );

      expect(jsonDecode(sent.body), {'service': 'brake_service'});
    });

    test('a second request to the same garage is a 409 failure', () async {
      final repo = repositoryFor(
        (_) async => http.Response(
          jsonEncode({
            'error': {
              'code': 'request_pending',
              'message': 'You already sent this garage a request.',
              'details': null,
            },
          }),
          409,
        ),
      );

      final result = await repo.requestService(
        const ServiceRequest(mechanicId: 'M01', serviceId: 'brake_service'),
      );

      final failure = (result as Err<void>).failure as ServerFailure;
      expect((failure.code, failure.statusCode), ('request_pending', 409));
    });
  });
}
