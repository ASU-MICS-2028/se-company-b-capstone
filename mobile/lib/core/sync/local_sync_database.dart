import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'sync_queue_item.dart';
import 'sync_status.dart';

/// Persistence contract for the ADR-007 local sync queue and offline service cache.
abstract interface class LocalSyncStore {
  Future<void> upsertQueueItem(SyncQueueItem item);
  Future<SyncQueueItem?> getQueueItem(String clientId);
  Future<List<SyncQueueItem>> listQueueItems({
    int? vehicleId,
    List<SyncStatus>? statuses,
  });
  Future<void> deleteQueueItem(String clientId);

  Future<void> replaceCachedServiceLogs(
    int vehicleId,
    List<CachedServiceLogRecord> logs,
  );
  Future<void> upsertCachedServiceLogs(List<CachedServiceLogRecord> logs);
  Future<List<CachedServiceLogRecord>> listCachedServiceLogs(int vehicleId);

  Future<void> clearAll();
  Future<void> close();
}

/// SQLite-backed implementation of [LocalSyncStore] using `sqflite`.
class SqliteLocalSyncStore implements LocalSyncStore {
  SqliteLocalSyncStore({
    DatabaseFactory? databaseFactoryOverride,
    String? databasePathOverride,
  }) : _databaseFactoryOverride = databaseFactoryOverride,
       _databasePathOverride = databasePathOverride;

  static const String _dbName = 'autocare_sync.db';
  static const int _dbVersion = 1;

  static const String _queueTable = 'sync_queue';
  static const String _cachedLogsTable = 'cached_service_logs';

  final DatabaseFactory? _databaseFactoryOverride;
  final String? _databasePathOverride;
  Database? _db;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    final factory = _databaseFactoryOverride ?? databaseFactory;
    final path =
        _databasePathOverride ?? p.join(await factory.getDatabasesPath(), _dbName);

    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_queueTable (
              client_id TEXT PRIMARY KEY,
              vehicle_id INTEGER NOT NULL,
              operation_type TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              status TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              retry_count INTEGER NOT NULL DEFAULT 0,
              next_attempt_at TEXT,
              conflict_code TEXT,
              conflict_message TEXT,
              conflict_details_json TEXT
            )
          ''');
          await db.execute('''
            CREATE INDEX idx_sync_queue_vehicle_status
            ON $_queueTable (vehicle_id, status, created_at)
          ''');
          await db.execute('''
            CREATE TABLE $_cachedLogsTable (
              server_id INTEGER PRIMARY KEY,
              vehicle_id INTEGER NOT NULL,
              service_key TEXT NOT NULL,
              service_date TEXT NOT NULL,
              odometer_km INTEGER,
              confirmed INTEGER NOT NULL DEFAULT 0,
              oil_meets_spec INTEGER,
              minder_reset_on TEXT,
              notes TEXT,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE INDEX idx_cached_logs_vehicle_date
            ON $_cachedLogsTable (vehicle_id, service_date DESC, server_id DESC)
          ''');
        },
      ),
    );
    _db = db;
    return db;
  }

  @override
  Future<void> upsertQueueItem(SyncQueueItem item) async {
    final db = await _open();
    await db.insert(
      _queueTable,
      item.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<SyncQueueItem?> getQueueItem(String clientId) async {
    final db = await _open();
    final rows = await db.query(
      _queueTable,
      where: 'client_id = ?',
      whereArgs: [clientId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SyncQueueItem.fromDbMap(rows.first);
  }

  @override
  Future<List<SyncQueueItem>> listQueueItems({
    int? vehicleId,
    List<SyncStatus>? statuses,
  }) async {
    final db = await _open();
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (vehicleId != null) {
      whereClauses.add('vehicle_id = ?');
      whereArgs.add(vehicleId);
    }
    if (statuses != null && statuses.isNotEmpty) {
      final placeholders = List.filled(statuses.length, '?').join(', ');
      whereClauses.add('status IN ($placeholders)');
      whereArgs.addAll(statuses.map((s) => s.wire));
    }

    final rows = await db.query(
      _queueTable,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'created_at ASC',
    );
    return rows.map(SyncQueueItem.fromDbMap).toList();
  }

  @override
  Future<void> deleteQueueItem(String clientId) async {
    final db = await _open();
    await db.delete(
      _queueTable,
      where: 'client_id = ?',
      whereArgs: [clientId],
    );
  }

  @override
  Future<void> replaceCachedServiceLogs(
    int vehicleId,
    List<CachedServiceLogRecord> logs,
  ) async {
    final db = await _open();
    await db.transaction((txn) async {
      await txn.delete(
        _cachedLogsTable,
        where: 'vehicle_id = ?',
        whereArgs: [vehicleId],
      );
      for (final log in logs) {
        await txn.insert(
          _cachedLogsTable,
          log.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> upsertCachedServiceLogs(
    List<CachedServiceLogRecord> logs,
  ) async {
    if (logs.isEmpty) return;
    final db = await _open();
    await db.transaction((txn) async {
      for (final log in logs) {
        await txn.insert(
          _cachedLogsTable,
          log.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<List<CachedServiceLogRecord>> listCachedServiceLogs(
    int vehicleId,
  ) async {
    final db = await _open();
    final rows = await db.query(
      _cachedLogsTable,
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'service_date DESC, server_id DESC',
    );
    return rows.map(CachedServiceLogRecord.fromDbMap).toList();
  }

  @override
  Future<void> clearAll() async {
    final db = await _open();
    await db.delete(_queueTable);
    await db.delete(_cachedLogsTable);
  }

  @override
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}

/// Lightweight in-memory store for widget tests without native SQLite setup.
class InMemoryLocalSyncStore implements LocalSyncStore {
  final Map<String, SyncQueueItem> _queue = {};
  final Map<int, List<CachedServiceLogRecord>> _logs = {};

  @override
  Future<void> upsertQueueItem(SyncQueueItem item) async {
    _queue[item.clientId] = item;
  }

  @override
  Future<SyncQueueItem?> getQueueItem(String clientId) async =>
      _queue[clientId];

  @override
  Future<List<SyncQueueItem>> listQueueItems({
    int? vehicleId,
    List<SyncStatus>? statuses,
  }) async {
    final items = _queue.values.where((item) {
      if (vehicleId != null && item.vehicleId != vehicleId) return false;
      if (statuses != null &&
          statuses.isNotEmpty &&
          !statuses.contains(item.status)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  @override
  Future<void> deleteQueueItem(String clientId) async {
    _queue.remove(clientId);
  }

  @override
  Future<void> replaceCachedServiceLogs(
    int vehicleId,
    List<CachedServiceLogRecord> logs,
  ) async {
    _logs[vehicleId] = List<CachedServiceLogRecord>.from(logs);
  }

  @override
  Future<void> upsertCachedServiceLogs(
    List<CachedServiceLogRecord> logs,
  ) async {
    for (final log in logs) {
      final list = List<CachedServiceLogRecord>.from(
        _logs[log.vehicleId] ?? const [],
      );
      list.removeWhere((e) => e.serverId == log.serverId);
      list.add(log);
      list.sort((a, b) {
        final dateCmp = b.serviceDate.compareTo(a.serviceDate);
        if (dateCmp != 0) return dateCmp;
        return b.serverId.compareTo(a.serverId);
      });
      _logs[log.vehicleId] = list;
    }
  }

  @override
  Future<List<CachedServiceLogRecord>> listCachedServiceLogs(
    int vehicleId,
  ) async {
    final list = List<CachedServiceLogRecord>.from(_logs[vehicleId] ?? const []);
    list.sort((a, b) {
      final dateCmp = b.serviceDate.compareTo(a.serviceDate);
      if (dateCmp != 0) return dateCmp;
      return b.serverId.compareTo(a.serverId);
    });
    return list;
  }

  @override
  Future<void> clearAll() async {
    _queue.clear();
    _logs.clear();
  }

  @override
  Future<void> close() async {}
}
