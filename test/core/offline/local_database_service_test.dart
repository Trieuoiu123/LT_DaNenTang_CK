import 'package:dngo/core/offline/local_database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late LocalDatabaseService dbService;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await dbService.database;
  });

  tearDown(() async {
    await dbService.close();
  });

  group('LocalDatabaseService', () {
    test('stores and retrieves cache records by key and collection', () async {
      await dbService.putCache(
        key: 'ing_1',
        collection: 'ingredients',
        payload: {'id': 'NL01', 'name': 'Thịt bò'},
      );
      await dbService.putCache(
        key: 'ing_2',
        collection: 'ingredients',
        payload: {'id': 'NL02', 'name': 'Rau muống'},
      );

      final single = await dbService.getCache('ing_1');
      final list = await dbService.getCacheByCollection('ingredients');

      expect(single?['name'], 'Thịt bò');
      expect(list, hasLength(2));

      await dbService.clearCache(collection: 'ingredients');
      expect(await dbService.getCache('ing_1'), isNull);
    });

    test('manages local cart items and sync queue lifecycle', () async {
      await dbService.upsertLocalCartItem(
        LocalCartRecord(
          id: 'NL01_GH01',
          userId: 'U01',
          ingredientId: 'NL01',
          stallId: 'GH01',
          payload: {'quantity': 2, 'price': 100000},
          updatedAt: DateTime(2026, 12, 8, 10, 0),
          syncStatus: 'pending',
        ),
      );

      final cartItems = await dbService.getLocalCartItems(userId: 'U01');
      expect(cartItems, hasLength(1));
      expect(cartItems.first.payload['quantity'], 2);

      final opId = await dbService.enqueueSyncOperation(
        entityType: 'cart',
        entityId: 'NL01_GH01',
        operation: 'upsert',
        payload: {'ingredientId': 'NL01', 'stallId': 'GH01', 'quantity': 2},
      );

      expect(await dbService.getPendingSyncCount(), 1);
      final pending = await dbService.getPendingSyncOperations();
      expect(pending.first.id, opId);

      await dbService.markSyncOperationFailed(opId, 'timeout');
      final retried = await dbService.getPendingSyncOperations();
      expect(retried.first.retryCount, 1);
      expect(retried.first.lastError, 'timeout');

      await dbService.markSyncOperationDone(opId);
      expect(await dbService.getPendingSyncCount(), 0);
    });
  });
}
