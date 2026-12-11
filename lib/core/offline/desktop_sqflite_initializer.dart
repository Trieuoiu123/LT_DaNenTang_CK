import 'desktop_sqflite_initializer_stub.dart'
    if (dart.library.io) 'desktop_sqflite_initializer_io.dart' as impl;

/// Khởi tạo `sqflite_common_ffi` trên Desktop (Windows/Linux) nếu cần.
/// Trả về `true` nếu SQLite khả dụng trên nền tảng hiện tại.
bool initDesktopSqfliteIfNeeded() {
  return impl.initDesktopSqfliteIfNeeded();
}

/// Trả về thư mục lưu DB cục bộ phù hợp trên Desktop (hoặc `null` để dùng mặc định).
Future<String?> resolveDesktopDatabaseDirectory() {
  return impl.resolveDesktopDatabaseDirectory();
}
