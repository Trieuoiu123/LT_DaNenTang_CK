import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';
import '../utils/app_logger.dart';

/// Khởi tạo Firebase, cấu hình Firestore Offline Persistence và Emulator Suite.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool isInitialized = false;

  static const bool useEmulator = bool.fromEnvironment(
    'USE_FIREBASE_EMULATOR',
    defaultValue: false,
  );

  static const String emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: 'localhost',
  );

  /// Khởi tạo Firebase an toàn. Nếu dự án chưa gắn cấu hình Firebase thật
  /// (chưa truyền --dart-define hoặc chưa có google-services.json), app sẽ
  /// giữ `isInitialized = false` và tự động hoạt động qua tầng dữ liệu dự phòng.
  static Future<bool> initialize() async {
    if (isInitialized) return true;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
      AppLogger.info(
        'Firebase native SDK chưa hỗ trợ Linux, chạy ở chế độ offline/REST fallback.',
      );
      isInitialized = false;
      return false;
    }

    try {
      if (Firebase.apps.isEmpty) {
        if (DefaultFirebaseOptions.isConfigured) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        } else if (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS ||
                defaultTargetPlatform == TargetPlatform.macOS)) {
          // Thử dùng native config (google-services.json / GoogleService-Info.plist)
          await Firebase.initializeApp();
        } else {
          AppLogger.info(
            'Firebase chưa cấu hình (--dart-define), chạy ở chế độ fallback.',
          );
          isInitialized = false;
          return false;
        }
      }

      // Bật Firestore Offline Persistence để đọc/ghi cục bộ khi mất mạng
      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (e) {
        AppLogger.warning('⚠️ Firestore settings persistence skipped: $e');
      }

      if (useEmulator) {
        final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? (emulatorHost == 'localhost' ? '10.0.2.2' : emulatorHost)
            : emulatorHost;
        await FirebaseAuth.instance.useAuthEmulator(host, 9099);
        FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
        AppLogger.info('🔥 Connected to Firebase Emulator Suite at $host');
      }

      isInitialized = true;
      AppLogger.info('🔥 Firebase initialized with Firestore Offline Persistence');
      return true;
    } catch (e) {
      AppLogger.warning('⚠️ Firebase initialization skipped: $e');
      isInitialized = false;
      return false;
    }
  }
}
