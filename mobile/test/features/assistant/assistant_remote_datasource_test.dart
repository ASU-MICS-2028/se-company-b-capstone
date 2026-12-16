import 'dart:convert';
import 'dart:io';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/assistant/data/datasources/assistant_remote_datasource.dart';
import 'package:autocare_mobile/features/assistant/data/repositories/assistant_repository_impl.dart';
import 'package:autocare_mobile/features/assistant/domain/entities/assistant_entities.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/geo_point.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('posts the multipart fields the assistant contract expects', () async {
    final dir = Directory.systemTemp.createTempSync('assistant_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final wav = File('${dir.path}/rec_123.wav')..writeAsBytesSync([1, 2, 3]);
    final jpg = File('${dir.path}/photo.jpg')..writeAsBytesSync([4, 5, 6]);

    late http.Request captured;
    final api = ApiClient(
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'reply': 'Sounds like a worn belt.',
            'urgency': 'soon',
            'suggestions': ['Only when cold', ' ', 'a', 'b', 'c'],
            'find_mechanic': true,
            'sound': {
              'label': 'worn_belt',
              'confidence': 0.87,
              'top': [
                {'label': 'worn_belt', 'confidence': 0.87},
                {'label': 'knocking', 'confidence': 0.1},
              ],
            },
          }),
          200,
        );
      }),
      baseUrl: 'http://localhost:8000',
      tokenProvider: () async => 'tok',
    );

    final reply = await AssistantRemoteDataSource(api).send(
      history: [
        for (var i = 0; i < 25; i++) HistoryTurn(isUser: i.isEven, text: '$i'),
      ],
      text: 'It squeals',
      audio: AudioClip(path: wav.path, duration: const Duration(seconds: 3)),
      imagePath: jpg.path,
    );

    expect(captured.method, 'POST');
    expect(
      captured.url.toString(),
      'http://localhost:8000/api/v1/assistant/messages',
    );
    expect(captured.headers['authorization'], 'Bearer tok');
    expect(captured.headers['content-type'], startsWith('multipart/form-data'));

    final body = latin1.decode(captured.bodyBytes);
    // Only the last 20 turns, as {role, text}.
    final history = [
      for (var i = 5; i < 25; i++)
        {'role': i.isEven ? 'user' : 'assistant', 'text': '$i'},
    ];
    expect(body, contains('name="history"\r\n\r\n${jsonEncode(history)}\r\n'));
    expect(body, contains('name="text"\r\n\r\nIt squeals\r\n'));
    expect(body, contains('name="audio"; filename="engine.wav"'));
    expect(body, contains('content-type: audio/wav'));
    expect(body, contains('name="image"; filename="photo.jpg"'));
    expect(body, contains('content-type: image/jpeg'));
    expect(body, isNot(contains('name="lat"'))); // only when shared

    expect(
      reply,
      const AssistantReply(
        reply: 'Sounds like a worn belt.',
        urgency: Urgency.soon,
        suggestions: ['Only when cold', 'a', 'b'],
        findMechanic: true,
        sound: SoundMatch(
          label: 'worn_belt',
          confidence: 0.87,
          top: [
            SoundGuess(label: 'worn_belt', confidence: 0.87),
            SoundGuess(label: 'knocking', confidence: 0.1),
          ],
        ),
      ),
    );
  });

  test('sends a shared location as lat/lng and reads needs_location and '
      'the mechanics', () async {
    late http.Request captured;
    final api = ApiClient(
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'reply': 'Here are brake mechanics near you.',
            'urgency': 'none',
            'suggestions': [],
            'find_mechanic': true,
            'needs_location': false,
            'mechanics': [
              {
                'id': 'M01',
                'name': 'DEMO - Kojo Auto Works',
                'neighbourhood': 'Osu',
                'distance_km': 0.0,
                'availability': 'available',
                'service': 'Brake inspection and repair',
                'assessed_for_service': true,
                'is_demo': true,
              },
              {
                'id': 'M09',
                'name': 'Somewhere',
                'neighbourhood': 'Labone',
                'distance_km': 2,
                'availability': 'on_holiday', // unknown status
                'service': 'Brake inspection and repair',
                'assessed_for_service': false,
                'is_demo': false,
              },
            ],
            'sound': null,
          }),
          200,
        );
      }),
      baseUrl: 'http://localhost:8000',
      tokenProvider: () async => 'tok',
    );

    final reply = await AssistantRemoteDataSource(api).send(
      history: const [],
      text: 'Mechanic near me',
      location: const GeoPoint(5.556, -0.182),
    );

    final body = latin1.decode(captured.bodyBytes);
    expect(body, contains('name="lat"\r\n\r\n5.556\r\n'));
    expect(body, contains('name="lng"\r\n\r\n-0.182\r\n'));
    expect(reply.needsLocation, isFalse);
    expect(reply.mechanics, const [
      AssistantMechanic(
        id: 'M01',
        name: 'DEMO - Kojo Auto Works',
        neighbourhood: 'Osu',
        distanceKm: 0,
        availability: AvailabilityStatus.available,
        service: 'Brake inspection and repair',
        assessedForService: true,
        isDemo: true,
      ),
      AssistantMechanic(
        id: 'M09',
        name: 'Somewhere',
        neighbourhood: 'Labone',
        distanceKm: 2,
        availability: AvailabilityStatus.unknown,
        service: 'Brake inspection and repair',
      ),
    ]);
    expect(
      assistantReplyFromJson({'reply': 'x', 'needs_location': true}),
      const AssistantReply(reply: 'x', needsLocation: true),
    );
  });

  test('a recording that is gone fails as attachment_missing, with no '
      'request', () async {
    var requests = 0;
    final api = ApiClient(
      client: MockClient((_) async {
        requests++;
        return http.Response('{}', 200);
      }),
      baseUrl: 'http://localhost:8000',
      tokenProvider: () async => 'tok',
    );
    final result = await AssistantRepositoryImpl(AssistantRemoteDataSource(api))
        .send(
          history: const [],
          audio: const AudioClip(
            path: '/nonexistent/engine.wav',
            duration: Duration(seconds: 3),
          ),
        );
    expect(result, isA<Err<AssistantReply>>());
    final failure = (result as Err<AssistantReply>).failure;
    expect(failure, isA<ValidationFailure>());
    expect(failure.code, 'attachment_missing');
    expect(requests, 0);
  });
}
