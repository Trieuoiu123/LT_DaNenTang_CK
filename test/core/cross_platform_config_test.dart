import 'package:dngo/core/offline/local_database_service.dart';
import 'package:dngo/core/services/local_storage_service.dart';
import 'package:dngo/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('DefaultFirebaseOptions cross-platform', () {
    test('provides non-empty options for Web, Android, iOS, macOS, Windows', () {
      final platforms = [
        DefaultFirebaseOptions.web,
        DefaultFirebaseOptions.android,
        DefaultFirebaseOptions.ios,
        DefaultFirebaseOptions.macos,
        DefaultFirebaseOptions.windows,
      ];

      for (final opts in platforms) {
        expect(opts.apiKey, isNotEmpty);
        expect(opts.appId, isNotEmpty);
        expect(opts.projectId, isNotEmpty);
        expect(opts.messagingSenderId, isNotEmpty);
      }

      expect(DefaultFirebaseOptions.ios.iosBundleId, 'com.dngo.app');
      expect(DefaultFirebaseOptions.macos.iosBundleId, 'com.dngo.app');
    });

    test('currentPlatform resolves Windows/macOS/iOS and rejects Linux native', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(
        DefaultFirebaseOptions.currentPlatform.appId,
        DefaultFirebaseOptions.windows.appId,
      );

      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(
        DefaultFirebaseOptions.currentPlatform.iosBundleId,
        'com.dngo.app',
      );

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        DefaultFirebaseOptions.currentPlatform.iosBundleId,
        'com.dngo.app',
      );

      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(
        () => DefaultFirebaseOptions.currentPlatform,
        throwsUnsupportedError,
      );
      expect(DefaultFirebaseOptions.isConfigured, isFalse);
    });
  });

  group('LocalDatabaseService memory fallback', () {
    test('supports cache, local cart and sync queue when SQLite FFI is disabled',
        () async {
      SharedPreferences.setMockInitialValues({});
      final db = LocalDatabaseService(forceMemoryFallback: true);

      expect(db.isUsingMemoryFallback, isTrue);

      await db.putCache(
        key: 'item_1',
        collection: 'ingredients',
        payload: {'id': 'NL01', 'name': 'Cà chua'},
      );
      final cached = await db.getCache('item_1');
      expect(cached?['name'], 'Cà chua');

      await db.upsertLocalCartItem(
        LocalCartRecord(
          id: 'NL01_GH01',
          userId: 'U01',
          ingredientId: 'NL01',
          stallId: 'GH01',
          payload: const {'quantity': 2},
          updatedAt: DateTime(2026, 12, 11),
          syncStatus: 'pending',
        ),
      );
      final cartItems = await db.getLocalCartItems(userId: 'U01');
      expect(cartItems, hasLength(1));
      expect(cartItems.first.payload['quantity'], 2);

      final opId = await db.enqueueSyncOperation(
        entityType: 'cart',
        entityId: 'NL01_GH01',
        operation: 'upsert',
        payload: const {'quantity': 2},
      );
      expect(await db.getPendingSyncCount(), 1);

      await db.markSyncOperationDone(opId);
      expect(await db.getPendingSyncCount(), 0);
      await db.close();
    });
  });

  group('LocalStorageService cross-platform fallback', () {
    test('saveToken, getToken and clear succeed when secure channel is absent',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorageService.getInstance();

      final saved = await storage.saveToken('token-cross-platform');
      expect(saved, isTrue);
      expect(await storage.getToken(), 'token-cross-platform');

      final savedUser = await storage.saveUserData({'id': 'U01', 'role': 'buyer'});
      expect(savedUser, isTrue);
      final user = await storage.getUserData();
      expect(user?['id'], 'U01');

      final cleared = await storage.clear();
      expect(cleared, isTrue);
      expect(await storage.getToken(), isNull);
      expect(await storage.getUserData(), isNull);
    });
  });
}
