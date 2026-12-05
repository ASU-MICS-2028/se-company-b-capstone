import 'dart:convert';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/mechanics/data/datasources/mechanics_remote_datasource.dart';
import 'package:autocare_mobile/features/mechanics/data/repositories/mechanics_repository_impl.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_query.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_category.dart';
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
}
