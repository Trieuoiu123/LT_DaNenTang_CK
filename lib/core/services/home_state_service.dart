import 'dart:async';
import '../../feature/buyer/home/presentation/cubit/home_cubit.dart';

/// Service để quản lý global state của Home
/// Giữ HomeCubit sống suốt phiên đăng nhập
class HomeStateService {
  static HomeCubit? _homeCubit;

  /// Lấy hoặc tạo HomeCubit instance
  static HomeCubit getOrCreateHomeCubit() {
    _homeCubit ??= HomeCubit()..initializeHome();
    return _homeCubit!;
  }

  /// Lấy HomeCubit hiện tại (nếu có)
  static HomeCubit? getHomeCubit() {
    return _homeCubit;
  }

  /// Reset HomeCubit (khi logout) — đóng ở microtask sau để tránh lỗi với frame đang chuyển route.
  static void reset() {
    final old = _homeCubit;
    _homeCubit = null;
    if (old != null && !old.isClosed) {
      unawaited(Future<void>.microtask(() async {
        if (!old.isClosed) {
          await old.close();
        }
      }));
    }
  }

  /// Kiểm tra xem HomeCubit đã được khởi tạo chưa
  static bool isInitialized() {
    return _homeCubit != null;
  }
}
