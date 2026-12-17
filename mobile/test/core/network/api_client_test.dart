import 'dart:convert';
import 'dart:io';

import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiClient', () {
    test('parses JSON object and attaches Bearer token when authenticated', () async {
      late http.Request captured;
      final mockClient = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({'status': 'ok', 'db': 'ok', 'version': '0.1.0'}),
          200,
        );
      });

      final api = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
        tokenProvider: () async => 'secret-token',
      );

      final result = await api.getJson('/api/health', authenticated: true);

      expect(captured.url.toString(), 'http://localhost:8000/api/health');
      expect(
        captured.headers[HttpHeaders.authorizationHeader],
        'Bearer secret-token',
      );
      expect(result, {'status': 'ok', 'db': 'ok', 'version': '0.1.0'});
    });

    test('parses backend error envelope into ApiException', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'account_exists',
              'message': 'An account with this email exists',
              'details': {'field': 'email'},
            },
          }),
          409,
        );
      });

      final api = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );

      await expectLater(
        () => api.postJson('/api/v1/auth/register', body: {'email': 'a@b.com'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', 'account_exists')
              .having(
                (e) => e.message,
                'message',
                'An account with this email exists',
              ),
        ),
      );
    });

    test('maps socket failures into NetworkException', () async {
      final mockClient = MockClient((_) async {
        throw const SocketException('Connection refused');
      });

      final api = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );

      await expectLater(
        () => api.getJson('/api/health'),
        throwsA(isA<NetworkException>()),
      );
    });

    test(
      'triggers onUnauthorized on 401 for authenticated requests only',
      () async {
        var unauthorizedCount = 0;
        final mockClient = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'unauthorized',
                'message': 'Sign in to continue',
              },
            }),
            401,
          );
        });

        final api = ApiClient(
          client: mockClient,
          baseUrl: 'http://localhost:8000',
          onUnauthorized: () async => unauthorizedCount++,
        );

        await expectLater(
          () => api.postJson(
            '/api/v1/auth/login',
            body: {'login': 'a@b.com', 'password': 'wrong'},
            authenticated: false,
          ),
          throwsA(isA<ApiException>()),
        );
        expect(unauthorizedCount, 0);

        await expectLater(
          () => api.getJson('/api/v1/auth/me', authenticated: true),
          throwsA(isA<ApiException>()),
        );
        expect(unauthorizedCount, 1);
      },
    );
  
    test('getList returns a top-level JSON array', () async {
      final api = ApiClient(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode([
              {'name': 'Osu'},
            ]),
            200,
          ),
        ),
        baseUrl: 'http://localhost:8000',
      );

      expect(await api.getList('/api/v1/neighbourhoods'), [
        {'name': 'Osu'},
      ]);
    });

    test('getList rejects an object response', () async {
      final api = ApiClient(
        client: MockClient(
          (_) async => http.Response(jsonEncode({'a': 1}), 200),
        ),
        baseUrl: 'http://localhost:8000',
      );

      expect(
        () => api.getList('/api/v1/neighbourhoods'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'invalid_response'),
        ),
      );
    });

    test('postMultipart refreshes on 401 and resends the files', () async {
      var token = 'old';
      final seen = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          seen.add(
            '${request.headers[HttpHeaders.authorizationHeader]} '
            '${request.body.contains('engine-bytes')}',
          );
          return token == 'old'
              ? http.Response('{}', 401)
              : http.Response(jsonEncode({'reply': 'ok'}), 200);
        }),
        baseUrl: 'http://localhost:8000',
        tokenProvider: () async => token,
        onRefresh: () async {
          token = 'new';
          return true;
        },
      );

      final result = await api.postMultipart(
        '/api/v1/assistant/messages',
        authenticated: true,
        files: () async => [
          http.MultipartFile.fromBytes('audio', utf8.encode('engine-bytes')),
        ],
      );

      expect(result, {'reply': 'ok'});
      expect(seen, ['Bearer old true', 'Bearer new true']);
    });
  });
}
