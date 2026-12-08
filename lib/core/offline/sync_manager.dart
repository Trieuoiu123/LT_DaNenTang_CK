import 'dart:async';
import '../utils/app_logger.dart';
import 'conflict_resolver.dart';
import 'connectivity_service.dart';
import 'local_database_service.dart';

enum SyncStateStatus { idle, offline, syncing, synced, error }

class SyncSnapshot {
  final SyncStateStatus status;
  final bool isOnline;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String? lastError;
  final List<ConflictRecord> resolvedConflicts;

  const SyncSnapshot({
    required this.status,
    required this.isOnline,
    required this.pendingCount,
    this.lastSyncedAt,
    this.lastError,
    this.resolvedConflicts = const [],
  });

  factory SyncSnapshot.initial({bool isOnline = true, int pendingCount = 0}) {
    return SyncSnapshot(
      status: isOnline ? SyncStateStatus.idle : SyncStateStatus.offline,
      isOnline: isOnline,
      pendingCount: pendingCount,
    );
  }
}

/// Hàm xử lý đồng bộ cho từng loại entity trong `sync_queue`.
typedef SyncOperationHandler = Future<ConflictRecord?> Function(
  SyncQueueItem item,
  ConflictResolver resolver,
);

/// Quản lý hàng đợi đồng bộ Offline -> Online, retry và xử lý xung đột.
class SyncManager {
  static const int maxRetries = 3;

  final ConnectivityService _connectivityService;
  final LocalDatabaseService _localDatabase;
  final ConflictResolver _conflictResolver;

  final Map<String, SyncOperationHandler> _handlers = {};
  final StreamController<SyncSnapshot> _statusController =
      StreamController<SyncSnapshot>.broadcast();

  StreamSubscription<bool>? _connectivitySub;
  bool _isSyncing = false;
  SyncSnapshot _currentSnapshot;

  SyncManager({
    required ConnectivityService connectivityService,
    required LocalDatabaseService localDatabase,
    ConflictResolver conflictResolver = const ConflictResolver(),
  })  : _connectivityService = connectivityService,
        _localDatabase = localDatabase,
        _conflictResolver = conflictResolver,
        _currentSnapshot = SyncSnapshot.initial(
          isOnline: connectivityService.currentOnline,
        ) {
    _connectivitySub = _connectivityService.onConnectivityChanged.listen(
      (online) async {
        await refreshPendingCount(isOnlineOverride: online);
        if (online) {
          await syncNow();
        }
      },
    );
  }

  SyncSnapshot get currentSnapshot => _currentSnapshot;
  Stream<SyncSnapshot> get statusStream => _statusController.stream;

  void registerHandler(String entityType, SyncOperationHandler handler) {
    _handlers[entityType] = handler;
  }

  Future<void> refreshPendingCount({bool? isOnlineOverride}) async {
    final online = isOnlineOverride ?? await _connectivityService.isOnline;
    final pending = await _localDatabase.getPendingSyncCount(
      maxRetries: maxRetries,
    );
    _emit(
      SyncSnapshot(
        status: online
            ? (_currentSnapshot.status == SyncStateStatus.offline
                ? SyncStateStatus.idle
                : _currentSnapshot.status)
            : SyncStateStatus.offline,
        isOnline: online,
        pendingCount: pending,
        lastSyncedAt: _currentSnapshot.lastSyncedAt,
        lastError: _currentSnapshot.lastError,
        resolvedConflicts: _currentSnapshot.resolvedConflicts,
      ),
    );
  }

  /// Thực thi đồng bộ ngay nếu thiết bị đang trực tuyến.
  Future<SyncSnapshot> syncNow() async {
    if (_isSyncing) return _currentSnapshot;

    final online = await _connectivityService.isOnline;
    final pendingBefore = await _localDatabase.getPendingSyncCount(
      maxRetries: maxRetries,
    );
    if (!online) {
      _emit(
        SyncSnapshot(
          status: SyncStateStatus.offline,
          isOnline: false,
          pendingCount: pendingBefore,
          lastSyncedAt: _currentSnapshot.lastSyncedAt,
          lastError: 'Không có kết nối mạng',
        ),
      );
      return _currentSnapshot;
    }

    final pendingItems = await _localDatabase.getPendingSyncOperations(
      maxRetries: maxRetries,
    );
    if (pendingItems.isEmpty) {
      _emit(
        SyncSnapshot(
          status: SyncStateStatus.synced,
          isOnline: true,
          pendingCount: 0,
          lastSyncedAt: _currentSnapshot.lastSyncedAt ?? DateTime.now(),
        ),
      );
      return _currentSnapshot;
    }

    _isSyncing = true;
    _emit(
      SyncSnapshot(
        status: SyncStateStatus.syncing,
        isOnline: true,
        pendingCount: pendingItems.length,
        lastSyncedAt: _currentSnapshot.lastSyncedAt,
      ),
    );

    final conflicts = <ConflictRecord>[];
    String? lastError;

    try {
      for (final item in pendingItems) {
        final handler = _handlers[item.entityType];
        if (handler == null) {
          lastError = 'Chưa đăng ký handler đồng bộ cho ${item.entityType}';
          await _localDatabase.markSyncOperationFailed(item.id, lastError);
          continue;
        }

        try {
          final conflict = await handler(item, _conflictResolver);
          if (conflict != null) {
            conflicts.add(conflict);
          }
          await _localDatabase.markSyncOperationDone(item.id);
        } catch (e) {
          lastError = e.toString();
          AppLogger.warning(
            '⚠️ [SYNC] Lỗi đồng bộ ${item.entityType}#${item.entityId}: $e',
          );
          await _localDatabase.markSyncOperationFailed(item.id, lastError);
        }
      }

      final remaining = await _localDatabase.getPendingSyncCount(
        maxRetries: maxRetries,
      );
      _emit(
        SyncSnapshot(
          status: remaining == 0 ? SyncStateStatus.synced : SyncStateStatus.error,
          isOnline: true,
          pendingCount: remaining,
          lastSyncedAt: remaining == 0 ? DateTime.now() : _currentSnapshot.lastSyncedAt,
          lastError: remaining == 0 ? null : lastError,
          resolvedConflicts: conflicts,
        ),
      );
    } finally {
      _isSyncing = false;
    }

    return _currentSnapshot;
  }

  void _emit(SyncSnapshot snapshot) {
    _currentSnapshot = snapshot;
    if (!_statusController.isClosed) {
      _statusController.add(snapshot);
    }
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    await _statusController.close();
  }
}
