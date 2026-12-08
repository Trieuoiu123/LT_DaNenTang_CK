import 'dart:async';
import 'package:dngo/core/offline/conflict_resolver.dart';
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/offline/sync_manager.dart';
import 'package:dngo/core/widgets/offline_status_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocalDatabaseService extends Mock implements LocalDatabaseService {}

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
  late MockLocalDatabaseService mockDb;
  late SyncManager syncManager;

  setUp(() {
    connectivity = FakeConnectivityService(initialOnline: false);
    mockDb = MockLocalDatabaseService();
    syncManager = SyncManager(
      connectivityService: connectivity,
      localDatabase: mockDb,
      conflictResolver: const ConflictResolver(),
    );
  });

  tearDown(() async {
    await syncManager.dispose();
    await connectivity.dispose();
  });

  testWidgets('OfflineStatusBanner shows offline count and hides after sync',
      (tester) async {
    var pendingCount = 1;
    final pendingItem = SyncQueueItem(
      id: 1,
      entityType: 'cart',
      entityId: 'NL01_GH01',
      operation: 'upsert',
      payload: const {'quantity': 1},
      clientUpdatedAt: DateTime(2026, 12, 8),
      retryCount: 0,
      status: 'pending',
    );

    when(() => mockDb.getPendingSyncCount(maxRetries: any(named: 'maxRetries')))
        .thenAnswer((_) async => pendingCount);
    when(() => mockDb.getPendingSyncOperations(
            maxRetries: any(named: 'maxRetries')))
        .thenAnswer((_) async => pendingCount > 0 ? [pendingItem] : []);
    when(() => mockDb.markSyncOperationDone(any())).thenAnswer((_) async {
      pendingCount = 0;
    });

    syncManager.registerHandler('cart', (item, resolver) async => null);
    await syncManager.refreshPendingCount();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfflineStatusBanner(syncManager: syncManager),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('Đang ngoại tuyến • 1 thay đổi chờ đồng bộ'),
      findsOneWidget,
    );

    connectivity.setOnline(true);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
    expect(syncManager.currentSnapshot.pendingCount, 0);
  });
}
