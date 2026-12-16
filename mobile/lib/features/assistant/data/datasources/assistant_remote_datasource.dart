import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../../core/network/api_client.dart';
import '../../../mechanics/domain/entities/availability.dart';
import '../../../mechanics/domain/entities/geo_point.dart';
import '../../domain/entities/assistant_entities.dart';

/// `POST /api/v1/assistant/messages` as `multipart/form-data`.
class AssistantRemoteDataSource {
  const AssistantRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  /// The backend reads at most this many earlier turns.
  static const maxHistory = 20;

  Future<AssistantReply> send({
    required List<HistoryTurn> history,
    String? text,
    AudioClip? audio,
    String? imagePath,
    GeoPoint? location,
  }) async {
    final recent = history.length > maxHistory
        ? history.sublist(history.length - maxHistory)
        : history;
    final json = await _apiClient.postMultipart(
      '/api/v1/assistant/messages',
      authenticated: true,
      fields: {
        'history': jsonEncode([
          for (final turn in recent)
            {'role': turn.isUser ? 'user' : 'assistant', 'text': turn.text},
        ]),
        if (text != null && text.isNotEmpty) 'text': text,
        // Only after the driver tapped "Use my location" for this message.
        if (location != null) ...{
          'lat': '${location.lat}',
          'lng': '${location.lng}',
        },
      },
      files: () async => [
        if (audio != null)
          await http.MultipartFile.fromPath(
            'audio',
            audio.path,
            filename: 'engine.wav',
            contentType: MediaType('audio', 'wav'),
          ),
        if (imagePath != null)
          await http.MultipartFile.fromPath(
            'image',
            imagePath,
            // ponytail: picks by extension; image_picker re-encodes resized
            // photos as JPEG except PNGs, so this holds for what it returns.
            contentType: imagePath.toLowerCase().endsWith('.png')
                ? MediaType('image', 'png')
                : MediaType('image', 'jpeg'),
          ),
      ],
    );
    return assistantReplyFromJson(json);
  }
}

AssistantReply assistantReplyFromJson(Map<String, dynamic> json) {
  final sound = json['sound'];
  return AssistantReply(
    reply: (json['reply'] as String?) ?? '',
    urgency: Urgency.parse(json['urgency']),
    suggestions: [
      for (final s in (json['suggestions'] as List<dynamic>? ?? []))
        if (s is String && s.trim().isNotEmpty) s.trim(),
    ].take(3).toList(),
    findMechanic: json['find_mechanic'] == true,
    needsLocation: json['needs_location'] == true,
    mechanics: [
      for (final m in (json['mechanics'] as List<dynamic>? ?? []))
        assistantMechanicFromJson(m as Map<String, dynamic>),
    ],
    sound: sound is Map<String, dynamic>
        ? SoundMatch(
            label: sound['label'] as String,
            confidence: (sound['confidence'] as num).toDouble(),
            top: [
              for (final guess in (sound['top'] as List<dynamic>? ?? []))
                SoundGuess(
                  label: (guess as Map<String, dynamic>)['label'] as String,
                  confidence: (guess['confidence'] as num).toDouble(),
                ),
            ],
          )
        : null,
  );
}

/// The API's mechanic shape; saved chats store the same keys.
AssistantMechanic assistantMechanicFromJson(Map<String, dynamic> json) =>
    AssistantMechanic(
      id: json['id'] as String,
      name: json['name'] as String,
      neighbourhood: json['neighbourhood'] as String? ?? '',
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0,
      availability: AvailabilityStatus.values.firstWhere(
        (s) => s.name == json['availability'],
        orElse: () => AvailabilityStatus.unknown,
      ),
      service: json['service'] as String? ?? '',
      assessedForService: json['assessed_for_service'] == true,
      isDemo: json['is_demo'] == true,
    );

Map<String, dynamic> assistantMechanicToJson(AssistantMechanic m) => {
  'id': m.id,
  'name': m.name,
  'neighbourhood': m.neighbourhood,
  'distance_km': m.distanceKm,
  'availability': m.availability.name,
  'service': m.service,
  'assessed_for_service': m.assessedForService,
  'is_demo': m.isDemo,
};
