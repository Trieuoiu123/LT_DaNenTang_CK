import 'dart:async';
import 'package:dngo/core/offline/conflict_resolver.dart';
import 'package:dngo/core/offline/connectivity_service.dart';
import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/offline/sync_manager.dart';
import 'package:dngo/core/services/order_service.dart';
import 'package:dngo/feature/buyer/cart/domain/repositories/cart_repository.dart';
import 'package:dngo/feature/buyer/order/data/datasources/firebase_order_datasource.dart';
import 'package:dngo/feature/buyer/order/data/repositories/order_repository_impl.dart';
import 'package:dngo/feature/buyer/order/domain/entities/order_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class MockFirebaseOrderDataSource extends Mock
    implements FirebaseOrderDataSource {}

class MockOrderService extends Mock implements OrderService {}

class MockCartRepository extends Mock implements CartRepository {}

class FakeConnectivityService implements ConnectivityService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online;

  FakeConnectivityService({bool initialOnline = true}) : _online = initialOnline;

  void setOnline(bool online) {
    _online = online;
    _controller.add(online);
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
  late MockFirebaseOrderDataSource mockFirebaseOrder;
  late MockOrderService mockRestOrder;
  late MockCartRepository mockCartRepo;
  late FakeConnectivityService connectivity;
  late LocalDatabaseService localDb;
  late SyncManager syncManager;
  late OrderRepositoryImpl repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    mockFirebaseOrder = MockFirebaseOrderDataSource();
    mockRestOrder = MockOrderService();
    mockCartRepo = MockCartRepository();
    connectivity = FakeConnectivityService(initialOnline: true);
    localDb = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await localDb.database;

    syncManager = SyncManager(
      connectivityService: connectivity,
      localDatabase: localDb,
      conflictResolver: const ConflictResolver(),
    );

    repository = OrderRepositoryImpl(
      firebaseDataSource: mockFirebaseOrder,
      restOrderService: mockRestOrder,
      cartRepository: mockCartRepo,
      localDb: localDb,
      connectivityService: connectivity,
      syncManager: syncManager,
      isFirebaseReady: () => true,
    );

    syncManager.registerHandler('order_cancel', (item, resolver) async {
      await repository.cancelOrder(item.entityId);
      return null;
    });
  });

  tearDown(() async {
    await syncManager.dispose();
    await connectivity.dispose();
    await localDb.close();
  });

  group('OrderRepositoryImpl Offline Cache & Sync', () {
    test('caches getOrderDetail and queues cancelOrder offline then syncs on reconnect',
        () async {
      when(() => mockFirebaseOrder.getOrderDetail('ORD-01')).thenAnswer(
        (_) async => const OrderDetailEntity(
          orderId: 'ORD-01',
          status: 'cho_xac_nhan',
          totalAmount: 220000,
          items: [
            OrderItemEntity(
              ingredientId: 'NL01',
              stallId: 'GH01',
              name: 'Thịt ba chỉ bò Úc',
              quantity: 1,
              price: 220000,
            ),
          ],
        ),
      );
      when(() => mockFirebaseOrder.cancelOrder('ORD-01'))
          .thenAnswer((_) async {});

      final onlineDetail = await repository.getOrderDetail('ORD-01');
      expect(onlineDetail.status, 'cho_xac_nhan');

      // Go offline -> read cached detail -> cancel order offline
      connectivity.setOnline(false);
      await syncManager.refreshPendingCount(isOnlineOverride: false);

      final cachedDetail = await repository.getOrderDetail('ORD-01');
      expect(cachedDetail.items.single.name, 'Thịt ba chỉ bò Úc');

      await repository.cancelOrder('ORD-01');
      expect(await localDb.getPendingSyncCount(), 1);
      final updatedCached = await repository.getOrderDetail('ORD-01');
      expect(updatedCached.status, 'da_huy');

      // Reconnect -> SyncManager pushes order_cancel automatically
      connectivity.setOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      verify(() => mockFirebaseOrder.cancelOrder('ORD-01')).called(1);
      expect(await localDb.getPendingSyncCount(), 0);
      expect(syncManager.currentSnapshot.status, SyncStateStatus.synced);
    });
  });
}
