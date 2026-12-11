import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _initialized = false;
bool _ffiReady = false;

bool initDesktopSqfliteIfNeeded() {
  if (kIsWeb) return false;

  if (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux) {
    if (_initialized) return _ffiReady;
    _initialized = true;
    try {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _ffiReady = true;
      return true;
    } catch (_) {
      _ffiReady = false;
      return false;
    }
  }

  // Android / iOS / macOS sử dụng implementation sqflite native mặc định.
  return true;
}

Future<String?> resolveDesktopDatabaseDirectory() async {
  if (kIsWeb) return null;
  if (defaultTargetPlatform != TargetPlatform.windows &&
      defaultTargetPlatform != TargetPlatform.linux) {
    return null;
  }
  try {
    final dir = await getApplicationSupportDirectory();
    return dir.path;
  } catch (_) {
    return null;
  }
}
