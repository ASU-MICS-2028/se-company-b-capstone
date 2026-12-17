import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/error/failures.dart';
import '../domain/entities/assistant_entities.dart';
import 'datasources/assistant_remote_datasource.dart';

/// Assistant chats kept on this phone only, per signed-in user, so a shared
/// phone never shows one person's chats to another. The open chat is marked
/// active and comes back when the assistant reopens, until it is ended.
///
/// ponytail: one JSON list in shared preferences, capped at [maxSessions];
/// move to sqflite if chats ever need search or much longer histories.
/// Recordings and photos live in the app's own folder (see
/// [newAttachmentPath]) and are deleted with their chat.
class AssistantHistory {
  AssistantHistory(String userKey)
    : _sessionsKey = 'assistant_sessions_$userKey',
      _activeKey = 'assistant_active_$userKey',
      _mediaNoticeKey = 'assistant_media_notice_$userKey';

  static const maxSessions = 30;

  final String _sessionsKey;
  final String _activeKey;
  final String _mediaNoticeKey;

  /// Whether this user agreed that photos and recordings go to an AI service.
  Future<bool> mediaNoticeAccepted() async =>
      (await SharedPreferences.getInstance()).getBool(_mediaNoticeKey) ?? false;

  Future<void> acceptMediaNotice() async =>
      (await SharedPreferences.getInstance()).setBool(_mediaNoticeKey, true);

  /// Newest first.
  Future<List<ChatSession>> all() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null) return [];
    try {
      final list = [
        for (final s in jsonDecode(raw) as List<dynamic>)
          _session(s as Map<String, dynamic>),
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    } on Object {
      return []; // unreadable (older format): start clean rather than crash
    }
  }

  Future<ChatSession?> active() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_activeKey);
    if (id == null) return null;
    return (await all()).where((s) => s.id == id).firstOrNull;
  }

  Future<void> setActive(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    id == null
        ? await prefs.remove(_activeKey)
        : await prefs.setString(_activeKey, id);
  }

  Future<void> save(ChatSession session) async {
    final rest = (await all()).where((s) => s.id != session.id);
    final sessions = [session, ...rest];
    await _write(sessions.take(maxSessions).toList());
    await _deleteFiles(sessions.skip(maxSessions));
  }

  Future<void> delete(String id) async {
    final sessions = await all();
    await _write(sessions.where((s) => s.id != id).toList());
    await _deleteFiles(sessions.where((s) => s.id == id));
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_activeKey) == id) await prefs.remove(_activeKey);
  }

  Future<void> _deleteFiles(Iterable<ChatSession> sessions) async {
    for (final m in sessions.expand((s) => s.messages)) {
      for (final path in [?m.audio?.path, ?m.imagePath]) {
        await deleteAttachment(path);
      }
    }
  }

  Future<void> _write(List<ChatSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _sessionsKey,
      jsonEncode([for (final s in sessions) _sessionJson(s)]),
    );
  }
}

/// A new file path in the app's own folder for a recording or photo, so the
/// OS doesn't clear it from a saved chat the way it clears the temp folder.
///
/// ponytail: saved chats keep the absolute path. iOS moves the app's folder
/// on some updates, so older attachments then show the placeholder; store
/// paths relative to this folder if that matters.
Future<String> newAttachmentPath(String extension) async {
  final dir = Directory(
    p.join((await getApplicationSupportDirectory()).path, 'assistant'),
  );
  await dir.create(recursive: true);
  return p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}$extension');
}

/// Removes an attachment that is no longer needed; a missing file is fine.
Future<void> deleteAttachment(String path) async {
  try {
    await File(path).delete();
  } on FileSystemException {
    // already gone
  }
}

Map<String, dynamic> _sessionJson(ChatSession s) => {
  'id': s.id,
  'updated_at': s.updatedAt.toIso8601String(),
  'messages': [for (final m in s.messages) _messageJson(m)],
};

ChatSession _session(Map<String, dynamic> j) => ChatSession(
  id: j['id'] as String,
  updatedAt: DateTime.parse(j['updated_at'] as String),
  messages: [
    for (final m in j['messages'] as List<dynamic>)
      _message(m as Map<String, dynamic>),
  ],
);

Map<String, dynamic> _messageJson(ChatMessage m) => {
  'id': m.id,
  'role': m.role.name,
  if (m.text.isNotEmpty) 'text': m.text,
  if (m.audio case final a?)
    'audio': {'path': a.path, 'ms': a.duration.inMilliseconds},
  if (m.imagePath != null) 'image': m.imagePath,
  if (m.sound case final s?)
    'sound': {
      'label': s.label,
      'confidence': s.confidence,
      'top': [
        for (final g in s.top) {'label': g.label, 'confidence': g.confidence},
      ],
    },
  if (m.urgency != Urgency.none) 'urgency': m.urgency.name,
  if (m.suggestions.isNotEmpty) 'suggestions': m.suggestions,
  if (m.findMechanic) 'find_mechanic': true,
  if (m.needsLocation) 'needs_location': true,
  if (m.mechanics.isNotEmpty)
    'mechanics': [for (final x in m.mechanics) assistantMechanicToJson(x)],
  // The flag only: coordinates are never saved.
  if (m.sharedLocation) 'shared_location': true,
  if (m.failure case final f?)
    'failure': {
      'kind': switch (f) {
        NetworkFailure() => 'network',
        ValidationFailure() => 'validation',
        _ => 'server',
      },
      'message': f.message,
      'code': ?f.code,
      if (f is ServerFailure) 'status': ?f.statusCode,
    },
};

/// The repository only returns network, validation and server failures.
Failure? _failure(Map<String, dynamic>? j) {
  if (j == null) return null;
  final message = j['message'] as String? ?? '';
  final code = j['code'] as String?;
  return switch (j['kind']) {
    'network' => NetworkFailure(message),
    'validation' => ValidationFailure(message, code: code),
    _ => ServerFailure(message, code: code, statusCode: j['status'] as int?),
  };
}

ChatMessage _message(Map<String, dynamic> j) {
  final audio = j['audio'] as Map<String, dynamic>?;
  final sound = j['sound'] as Map<String, dynamic>?;
  return ChatMessage(
    id: j['id'] as int,
    role: ChatRole.values.byName(j['role'] as String),
    text: (j['text'] as String?) ?? '',
    audio: audio == null
        ? null
        : AudioClip(
            path: audio['path'] as String,
            duration: Duration(milliseconds: audio['ms'] as int),
          ),
    imagePath: j['image'] as String?,
    sound: sound == null
        ? null
        : SoundMatch(
            label: sound['label'] as String,
            confidence: (sound['confidence'] as num).toDouble(),
            top: [
              for (final g in sound['top'] as List<dynamic>)
                SoundGuess(
                  label: (g as Map<String, dynamic>)['label'] as String,
                  confidence: (g['confidence'] as num).toDouble(),
                ),
            ],
          ),
    urgency: Urgency.parse(j['urgency']),
    suggestions: [
      for (final s in (j['suggestions'] as List<dynamic>? ?? [])) s as String,
    ],
    findMechanic: j['find_mechanic'] == true,
    needsLocation: j['needs_location'] == true,
    mechanics: [
      for (final x in (j['mechanics'] as List<dynamic>? ?? []))
        assistantMechanicFromJson(x as Map<String, dynamic>),
    ],
    sharedLocation: j['shared_location'] == true,
    failure: _failure(j['failure'] as Map<String, dynamic>?),
  );
}
