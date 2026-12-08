import 'dart:async';
import 'package:dngo/core/offline/conflict_resolver.dart';
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/offline/sync_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeConnectivityService implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online;

  FakeConnectivityService({bool initialOnline = false})
      : _online = initialOnline;

  void setOnline(bool value) {
    _online = value;
    _controller.add(value);
  }

  @override
  bool get currentOnline => _online;

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  Future<void> dispose() => _controller.close();
}

void main() {
  late FakeConnectivityService connectivity;
  late LocalDatabaseService dbService;
  late SyncManager syncManager;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    connectivity = FakeConnectivityService(initialOnline: false);
    dbService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await dbService.database;
    syncManager = SyncManager(
      connectivityService: connectivity,
      localDatabase: dbService,
      conflictResolver: const ConflictResolver(),
    );
  });

  tearDown(() async {
    await syncManager.dispose();
    await connectivity.dispose();
    await dbService.close();
  });

  group('SyncManager', () {
    test('automatically flushes sync_queue when connectivity returns online',
        () async {
      final syncedIds = <String>[];
      syncManager.registerHandler('cart', (item, resolver) async {
        syncedIds.add(item.entityId);
        return ConflictRecord(
          entityType: item.entityType,
          entityId: item.entityId,
          winner: ConflictWinner.client,
          clientUpdatedAt: item.clientUpdatedAt,
          serverUpdatedAt: DateTime(2026, 12, 8, 9, 0),
          reason: 'client newer',
        );
      });

      await dbService.enqueueSyncOperation(
        entityType: 'cart',
        entityId: 'NL01_GH01',
        operation: 'upsert',
        payload: {'quantity': 3},
      );
      await syncManager.refreshPendingCount();
      expect(syncManager.currentSnapshot.pendingCount, 1);
      expect(syncManager.currentSnapshot.status, SyncStateStatus.offline);

      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(syncedIds, ['NL01_GH01']);
      expect(syncManager.currentSnapshot.status, SyncStateStatus.synced);
      expect(syncManager.currentSnapshot.pendingCount, 0);
      expect(syncManager.currentSnapshot.resolvedConflicts, hasLength(1));
    });

    test('increments retry count and emits error when handler throws', () async {
      connectivity.setOnline(true);
      syncManager.registerHandler('review', (item, resolver) async {
        throw Exception('500 server error');
      });

      await dbService.enqueueSyncOperation(
        entityType: 'review',
        entityId: 'R1',
        operation: 'create',
        payload: {'rating': 5},
      );

      final result = await syncManager.syncNow();
      expect(result.status, SyncStateStatus.error);
      expect(result.pendingCount, 1);
      final ops = await dbService.getPendingSyncOperations();
      expect(ops.first.retryCount, greaterThanOrEqualTo(1));
    });
  });
}
