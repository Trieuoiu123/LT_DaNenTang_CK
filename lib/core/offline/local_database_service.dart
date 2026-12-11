import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'desktop_sqflite_initializer.dart';

/// Một mục thao tác chờ đồng bộ trong bảng `sync_queue`.
class SyncQueueItem {
  final int id;
  final String entityType;
  final String entityId;
  final String operation;
  final Map<String, dynamic> payload;
  final DateTime clientUpdatedAt;
  final int retryCount;
  final String status;
  final String? lastError;

  const SyncQueueItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.clientUpdatedAt,
    required this.retryCount,
    required this.status,
    this.lastError,
  });

  factory SyncQueueItem.fromMap(Map<String, dynamic> map) {
    return SyncQueueItem(
      id: (map['id'] as num).toInt(),
      entityType: map['entity_type'] as String? ?? '',
      entityId: map['entity_id'] as String? ?? '',
      operation: map['operation'] as String? ?? '',
      payload: map['payload'] is String
          ? Map<String, dynamic>.from(jsonDecode(map['payload'] as String) as Map)
          : const <String, dynamic>{},
      clientUpdatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['client_updated_at'] as num?)?.toInt() ?? 0,
      ),
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'pending',
      lastError: map['last_error'] as String?,
    );
  }
}

/// Bản ghi giỏ hàng lưu cục bộ phục vụ đọc/ghi khi offline.
class LocalCartRecord {
  final String id;
  final String userId;
  final String ingredientId;
  final String stallId;
  final Map<String, dynamic> payload;
  final DateTime updatedAt;
  final String syncStatus;

  const LocalCartRecord({
    required this.id,
    required this.userId,
    required this.ingredientId,
    required this.stallId,
    required this.payload,
    required this.updatedAt,
    required this.syncStatus,
  });

  factory LocalCartRecord.fromMap(Map<String, dynamic> map) {
    return LocalCartRecord(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? '',
      ingredientId: map['ingredient_id'] as String? ?? '',
      stallId: map['stall_id'] as String? ?? '',
      payload: map['payload'] is String
          ? Map<String, dynamic>.from(jsonDecode(map['payload'] as String) as Map)
          : const <String, dynamic>{},
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['updated_at'] as num?)?.toInt() ?? 0,
      ),
      syncStatus: map['sync_status'] as String? ?? 'synced',
    );
  }
}

/// Cơ sở dữ liệu SQLite cục bộ cho Cache đọc offline, Local Cart và Sync Queue.
class LocalDatabaseService {
  static const String defaultDbName = 'dngo_offline.db';
  static const int _dbVersion = 1;

  final DatabaseFactory? _databaseFactory;
  final String _dbPath;
  final bool _fallbackActive;
  Database? _db;

  // Bộ nhớ tạm + SharedPreferences bền vững cho Flutter Web hoặc khi FFI không khả dụng
  static const String _webCacheKey = 'dngo_web_cache';
  static const String _webCartKey = 'dngo_web_cart';
  static const String _webSyncQueueKey = 'dngo_web_sync_queue';

  final Map<String, _CacheEntry> _memCache = {};
  final Map<String, LocalCartRecord> _memCart = {};
  final List<SyncQueueItem> _memSyncQueue = [];
  int _nextSyncId = 1;
  bool _webHydrated = false;

  bool get _useMemoryFallback =>
      (kIsWeb || _fallbackActive) && _databaseFactory == null;

  bool get isUsingMemoryFallback => _useMemoryFallback;

  LocalDatabaseService({
    DatabaseFactory? databaseFactory,
    String dbPath = defaultDbName,
    bool forceMemoryFallback = false,
  })  : _databaseFactory = databaseFactory,
        _dbPath = dbPath,
        _fallbackActive = forceMemoryFallback;

  Future<void> _ensureWebHydrated() async {
    if (_webHydrated) return;
    _webHydrated = true;
    try {
      final prefs = await SharedPreferences.getInstance();

      final rawCache = prefs.getString(_webCacheKey);
      if (rawCache != null && rawCache.isNotEmpty) {
        final decoded = jsonDecode(rawCache) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          if (value is Map) {
            final m = Map<String, dynamic>.from(value);
            _memCache[key] = _CacheEntry(
              collection: (m['collection'] ?? '').toString(),
              payload: m['payload'] is Map
                  ? Map<String, dynamic>.from(m['payload'] as Map)
                  : const {},
              updatedAtMs: (m['updated_at'] as num?)?.toInt() ?? 0,
            );
          }
        });
      }

      final rawCart = prefs.getString(_webCartKey);
      if (rawCart != null && rawCart.isNotEmpty) {
        final decoded = jsonDecode(rawCart) as List<dynamic>;
        for (final entry in decoded) {
          if (entry is Map) {
            final m = Map<String, dynamic>.from(entry);
            final record = LocalCartRecord(
              id: (m['id'] ?? '').toString(),
              userId: (m['user_id'] ?? '').toString(),
              ingredientId: (m['ingredient_id'] ?? '').toString(),
              stallId: (m['stall_id'] ?? '').toString(),
              payload: m['payload'] is Map
                  ? Map<String, dynamic>.from(m['payload'] as Map)
                  : const {},
              updatedAt: DateTime.fromMillisecondsSinceEpoch(
                (m['updated_at'] as num?)?.toInt() ?? 0,
              ),
              syncStatus: (m['sync_status'] ?? 'synced').toString(),
            );
            _memCart[record.id] = record;
          }
        }
      }

      final rawQueue = prefs.getString(_webSyncQueueKey);
      if (rawQueue != null && rawQueue.isNotEmpty) {
        final decoded = jsonDecode(rawQueue) as List<dynamic>;
        var maxId = 0;
        for (final entry in decoded) {
          if (entry is Map) {
            final m = Map<String, dynamic>.from(entry);
            final id = (m['id'] as num?)?.toInt() ?? (_nextSyncId++);
            if (id > maxId) maxId = id;
            _memSyncQueue.add(
              SyncQueueItem(
                id: id,
                entityType: (m['entity_type'] ?? '').toString(),
                entityId: (m['entity_id'] ?? '').toString(),
                operation: (m['operation'] ?? '').toString(),
                payload: m['payload'] is Map
                    ? Map<String, dynamic>.from(m['payload'] as Map)
                    : const {},
                clientUpdatedAt: DateTime.fromMillisecondsSinceEpoch(
                  (m['client_updated_at'] as num?)?.toInt() ?? 0,
                ),
                retryCount: (m['retry_count'] as num?)?.toInt() ?? 0,
                status: (m['status'] ?? 'pending').toString(),
                lastError: m['last_error']?.toString(),
              ),
            );
          }
        }
        if (maxId >= _nextSyncId) _nextSyncId = maxId + 1;
      }
    } catch (_) {
      // Bỏ qua nếu môi trường Web chưa sẵn sàng SharedPreferences
    }
  }

  Future<void> _persistWebCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serialized = _memCache.map(
        (key, value) => MapEntry(key, {
          'collection': value.collection,
          'payload': value.payload,
          'updated_at': value.updatedAtMs,
        }),
      );
      await prefs.setString(_webCacheKey, jsonEncode(serialized));
    } catch (_) {}
  }

  Future<void> _persistWebCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serialized = _memCart.values
          .map((r) => {
                'id': r.id,
                'user_id': r.userId,
                'ingredient_id': r.ingredientId,
                'stall_id': r.stallId,
                'payload': r.payload,
                'updated_at': r.updatedAt.millisecondsSinceEpoch,
                'sync_status': r.syncStatus,
              })
          .toList();
      await prefs.setString(_webCartKey, jsonEncode(serialized));
    } catch (_) {}
  }

  Future<void> _persistWebSyncQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serialized = _memSyncQueue
          .map((q) => {
                'id': q.id,
                'entity_type': q.entityType,
                'entity_id': q.entityId,
                'operation': q.operation,
                'payload': q.payload,
                'client_updated_at': q.clientUpdatedAt.millisecondsSinceEpoch,
                'retry_count': q.retryCount,
                'status': q.status,
                'last_error': q.lastError,
              })
          .toList();
      await prefs.setString(_webSyncQueueKey, jsonEncode(serialized));
    } catch (_) {}
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (_databaseFactory == null) {
      final ready = initDesktopSqfliteIfNeeded();
      if (!ready) {
        throw StateError('Desktop SQLite FFI unavailable');
      }
    }
    final factory = _databaseFactory ?? databaseFactory;
    final String resolvedPath;
    if (_dbPath == inMemoryDatabasePath || p.isAbsolute(_dbPath)) {
      resolvedPath = _dbPath;
    } else {
      final desktopDir = await resolveDesktopDatabaseDirectory();
      final basePath = desktopDir ?? await factory.getDatabasesPath();
      resolvedPath = p.join(basePath, _dbPath);
    }

    return factory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE cache_records (
              cache_key TEXT PRIMARY KEY,
              collection TEXT NOT NULL,
              payload TEXT NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE INDEX idx_cache_collection ON cache_records(collection)
          ''');
          await db.execute('''
            CREATE TABLE cart_local (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              ingredient_id TEXT NOT NULL,
              stall_id TEXT NOT NULL,
              payload TEXT NOT NULL,
              updated_at INTEGER NOT NULL,
              sync_status TEXT NOT NULL DEFAULT 'synced'
            )
          ''');
          await db.execute('''
            CREATE TABLE sync_queue (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              entity_type TEXT NOT NULL,
              entity_id TEXT NOT NULL,
              operation TEXT NOT NULL,
              payload TEXT NOT NULL,
              client_updated_at INTEGER NOT NULL,
              retry_count INTEGER NOT NULL DEFAULT 0,
              status TEXT NOT NULL DEFAULT 'pending',
              last_error TEXT
            )
          ''');
        },
      ),
    );
  }

  // ==================== Cache Read/Write ====================

  Future<void> putCache({
    required String key,
    required String collection,
    required Map<String, dynamic> payload,
    DateTime? updatedAt,
  }) async {
    final ts = (updatedAt ?? DateTime.now()).millisecondsSinceEpoch;
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      _memCache[key] = _CacheEntry(
        collection: collection,
        payload: Map<String, dynamic>.from(payload),
        updatedAtMs: ts,
      );
      await _persistWebCache();
      return;
    }
    final db = await database;
    await db.insert(
      'cache_records',
      {
        'cache_key': key,
        'collection': collection,
        'payload': jsonEncode(payload),
        'updated_at': ts,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getCache(String key) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      final entry = _memCache[key];
      return entry == null ? null : Map<String, dynamic>.from(entry.payload);
    }
    final db = await database;
    final rows = await db.query(
      'cache_records',
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['payload'] as String?;
    if (raw == null || raw.isEmpty) return null;
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<List<Map<String, dynamic>>> getCacheByCollection(String collection) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      final matches = _memCache.values
          .where((e) => e.collection == collection)
          .toList()
        ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      return matches
          .map((e) => Map<String, dynamic>.from(e.payload))
          .toList();
    }
    final db = await database;
    final rows = await db.query(
      'cache_records',
      where: 'collection = ?',
      whereArgs: [collection],
      orderBy: 'updated_at DESC',
    );
    return rows
        .map((row) => Map<String, dynamic>.from(
              jsonDecode(row['payload'] as String) as Map,
            ))
        .toList();
  }

  Future<void> clearCache({String? collection}) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      if (collection != null) {
        _memCache.removeWhere((_, entry) => entry.collection == collection);
      } else {
        _memCache.clear();
      }
      await _persistWebCache();
      return;
    }
    final db = await database;
    if (collection != null) {
      await db.delete(
        'cache_records',
        where: 'collection = ?',
        whereArgs: [collection],
      );
    } else {
      await db.delete('cache_records');
    }
  }

  // ==================== Local Cart ====================

  Future<void> upsertLocalCartItem(LocalCartRecord record) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      _memCart[record.id] = record;
      await _persistWebCart();
      return;
    }
    final db = await database;
    await db.insert(
      'cart_local',
      {
        'id': record.id,
        'user_id': record.userId,
        'ingredient_id': record.ingredientId,
        'stall_id': record.stallId,
        'payload': jsonEncode(record.payload),
        'updated_at': record.updatedAt.millisecondsSinceEpoch,
        'sync_status': record.syncStatus,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<LocalCartRecord>> getLocalCartItems({String? userId}) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      final list = _memCart.values
          .where((r) => userId == null || r.userId == userId)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    }
    final db = await database;
    final rows = userId != null
        ? await db.query(
            'cart_local',
            where: 'user_id = ?',
            whereArgs: [userId],
            orderBy: 'updated_at DESC',
          )
        : await db.query('cart_local', orderBy: 'updated_at DESC');
    return rows.map(LocalCartRecord.fromMap).toList();
  }

  Future<void> deleteLocalCartItem(String id) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      _memCart.remove(id);
      await _persistWebCart();
      return;
    }
    final db = await database;
    await db.delete('cart_local', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceLocalCartForUser(
    String userId,
    List<LocalCartRecord> items,
  ) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      _memCart.removeWhere((_, record) => record.userId == userId);
      for (final item in items) {
        _memCart[item.id] = item;
      }
      await _persistWebCart();
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('cart_local', where: 'user_id = ?', whereArgs: [userId]);
      for (final item in items) {
        await txn.insert(
          'cart_local',
          {
            'id': item.id,
            'user_id': item.userId,
            'ingredient_id': item.ingredientId,
            'stall_id': item.stallId,
            'payload': jsonEncode(item.payload),
            'updated_at': item.updatedAt.millisecondsSinceEpoch,
            'sync_status': item.syncStatus,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // ==================== Sync Queue (Outbox) ====================

  Future<int> enqueueSyncOperation({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
    DateTime? clientUpdatedAt,
  }) async {
    final ts = clientUpdatedAt ?? DateTime.now();
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      final id = _nextSyncId++;
      _memSyncQueue.add(
        SyncQueueItem(
          id: id,
          entityType: entityType,
          entityId: entityId,
          operation: operation,
          payload: Map<String, dynamic>.from(payload),
          clientUpdatedAt: ts,
          retryCount: 0,
          status: 'pending',
        ),
      );
      await _persistWebSyncQueue();
      return id;
    }
    final db = await database;
    return db.insert('sync_queue', {
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'payload': jsonEncode(payload),
      'client_updated_at': ts.millisecondsSinceEpoch,
      'retry_count': 0,
      'status': 'pending',
      'last_error': null,
    });
  }

  Future<List<SyncQueueItem>> getPendingSyncOperations({
    int maxRetries = 3,
  }) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      final pending = _memSyncQueue
          .where((item) =>
              (item.status == 'pending' || item.status == 'failed') &&
              item.retryCount < maxRetries)
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      return pending;
    }
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'status IN (?, ?) AND retry_count < ?',
      whereArgs: ['pending', 'failed', maxRetries],
      orderBy: 'id ASC',
    );
    return rows.map(SyncQueueItem.fromMap).toList();
  }

  Future<int> getPendingSyncCount({int maxRetries = 3}) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      return _memSyncQueue
          .where((item) =>
              (item.status == 'pending' || item.status == 'failed') &&
              item.retryCount < maxRetries)
          .length;
    }
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM sync_queue WHERE status IN (?, ?) AND retry_count < ?',
      ['pending', 'failed', maxRetries],
    );
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> markSyncOperationDone(int id) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      _memSyncQueue.removeWhere((item) => item.id == id);
      await _persistWebSyncQueue();
      return;
    }
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markSyncOperationFailed(int id, String error) async {
    if (_useMemoryFallback) {
      await _ensureWebHydrated();
      final index = _memSyncQueue.indexWhere((item) => item.id == id);
      if (index != -1) {
        final cur = _memSyncQueue[index];
        _memSyncQueue[index] = SyncQueueItem(
          id: cur.id,
          entityType: cur.entityType,
          entityId: cur.entityId,
          operation: cur.operation,
          payload: cur.payload,
          clientUpdatedAt: cur.clientUpdatedAt,
          retryCount: cur.retryCount + 1,
          status: 'failed',
          lastError: error,
        );
      }
      await _persistWebSyncQueue();
      return;
    }
    final db = await database;
    await db.rawUpdate(
      '''
      UPDATE sync_queue
      SET retry_count = retry_count + 1,
          status = 'failed',
          last_error = ?
      WHERE id = ?
      ''',
      [error, id],
    );
  }

  Future<void> close() async {
    if (_useMemoryFallback) {
      return;
    }
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}

class _CacheEntry {
  final String collection;
  final Map<String, dynamic> payload;
  final int updatedAtMs;

  const _CacheEntry({
    required this.collection,
    required this.payload,
    required this.updatedAtMs,
  });
}
