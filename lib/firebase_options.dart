import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase options cho dự án DNGO (`dngo-market-app`).
/// Mặc định sử dụng cấu hình của project `dngo-market-app` và vẫn hỗ trợ
/// ghi đè bất kỳ tham số nào qua `--dart-define`.
class DefaultFirebaseOptions {
  static const String _defaultProjectId = 'dngo-market-app';
  static const String _defaultMessagingSenderId = '1082424067377';
  static const String _defaultStorageBucket =
      'dngo-market-app.firebasestorage.app';
  static const String _defaultAuthDomain = 'dngo-market-app.firebaseapp.com';

  static const String _defaultAndroidApiKey =
      'AIzaSyAC04ptfjf4_ePFSPvM44SHjzmIt9_yVSo';
  static const String _defaultAndroidAppId =
      '1:1082424067377:android:f2aa073bfc4af47f305c10';

  static const String _defaultWebApiKey =
      'AIzaSyCFMED3sTGGbdSwMfirG2OVanf3oEJyIKs';
  static const String _defaultWebAppId =
      '1:1082424067377:web:45d77113f960d67c305c10';

  static const String _envApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _envAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _envIosApiKey =
      String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const String _envIosAppId =
      String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String _envIosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
    defaultValue: 'com.dngo.app',
  );
  static const String _envMacosApiKey =
      String.fromEnvironment('FIREBASE_MACOS_API_KEY');
  static const String _envMacosAppId =
      String.fromEnvironment('FIREBASE_MACOS_APP_ID');
  static const String _envMacosBundleId = String.fromEnvironment(
    'FIREBASE_MACOS_BUNDLE_ID',
    defaultValue: 'com.dngo.app',
  );
  static const String _envWindowsApiKey =
      String.fromEnvironment('FIREBASE_WINDOWS_API_KEY');
  static const String _envWindowsAppId =
      String.fromEnvironment('FIREBASE_WINDOWS_APP_ID');
  static const String _envMessagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID',
          defaultValue: _defaultMessagingSenderId);
  static const String _envProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: _defaultProjectId,
  );
  static const String _envStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: _defaultStorageBucket,
  );
  static const String _envAuthDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: _defaultAuthDomain,
  );

  /// Kiểm tra cấu hình Firebase đã đầy đủ chưa.
  static bool get isConfigured {
    if (kIsWeb) {
      return web.apiKey.isNotEmpty &&
          web.appId.isNotEmpty &&
          web.messagingSenderId.isNotEmpty &&
          web.projectId.isNotEmpty;
    }
    try {
      final opts = currentPlatform;
      return opts.apiKey.isNotEmpty &&
          opts.appId.isNotEmpty &&
          opts.messagingSenderId.isNotEmpty &&
          opts.projectId.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static FirebaseOptions get web => FirebaseOptions(
        apiKey: _envApiKey.isNotEmpty ? _envApiKey : _defaultWebApiKey,
        appId: _envAppId.isNotEmpty ? _envAppId : _defaultWebAppId,
        messagingSenderId: _envMessagingSenderId,
        projectId: _envProjectId,
        storageBucket: _envStorageBucket,
        authDomain: _envAuthDomain,
      );

  static FirebaseOptions get android => FirebaseOptions(
        apiKey: _envApiKey.isNotEmpty ? _envApiKey : _defaultAndroidApiKey,
        appId: _envAppId.isNotEmpty ? _envAppId : _defaultAndroidAppId,
        messagingSenderId: _envMessagingSenderId,
        projectId: _envProjectId,
        storageBucket: _envStorageBucket,
      );

  static FirebaseOptions get ios => FirebaseOptions(
        apiKey: _firstNonEmpty([
          _envIosApiKey,
          _envApiKey,
          _defaultWebApiKey,
        ]),
        appId: _firstNonEmpty([
          _envIosAppId,
          _envAppId,
          _defaultWebAppId,
        ]),
        messagingSenderId: _envMessagingSenderId,
        projectId: _envProjectId,
        storageBucket: _envStorageBucket,
        iosBundleId: _envIosBundleId,
      );

  static FirebaseOptions get macos => FirebaseOptions(
        apiKey: _firstNonEmpty([
          _envMacosApiKey,
          _envApiKey,
          _defaultWebApiKey,
        ]),
        appId: _firstNonEmpty([
          _envMacosAppId,
          _envAppId,
          _defaultWebAppId,
        ]),
        messagingSenderId: _envMessagingSenderId,
        projectId: _envProjectId,
        storageBucket: _envStorageBucket,
        iosBundleId: _envMacosBundleId,
      );

  static FirebaseOptions get windows => FirebaseOptions(
        apiKey: _firstNonEmpty([
          _envWindowsApiKey,
          _envApiKey,
          _defaultWebApiKey,
        ]),
        appId: _firstNonEmpty([
          _envWindowsAppId,
          _envAppId,
          _defaultWebAppId,
        ]),
        messagingSenderId: _envMessagingSenderId,
        projectId: _envProjectId,
        storageBucket: _envStorageBucket,
        authDomain: _envAuthDomain,
      );

  static String _firstNonEmpty(List<String> candidates) {
    for (final value in candidates) {
      if (value.isNotEmpty) return value;
    }
    return '';
  }
}
