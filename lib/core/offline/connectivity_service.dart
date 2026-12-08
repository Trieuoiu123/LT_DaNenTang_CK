import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Interface theo dõi trạng thái kết nối mạng.
abstract class ConnectivityService {
  Future<bool> get isOnline;
  bool get currentOnline;
  Stream<bool> get onConnectivityChanged;
  Future<void> dispose();
}

/// Triển khai kiểm tra kết nối mạng qua `connectivity_plus`.
class ConnectivityServiceImpl implements ConnectivityService {
  final Connectivity _connectivity;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _currentOnline = true;

  ConnectivityServiceImpl({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final online = _hasConnection(results);
      if (online != _currentOnline) {
        _currentOnline = online;
        if (!_controller.isClosed) {
          _controller.add(online);
        }
      }
    });
    _primeInitialStatus();
  }

  Future<void> _primeInitialStatus() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _currentOnline = _hasConnection(results);
      if (!_controller.isClosed) {
        _controller.add(_currentOnline);
      }
    } catch (_) {
      // Giữ mặc định true nếu nền tảng test không cung cấp plugin channel
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  bool get currentOnline => _currentOnline;

  @override
  Future<bool> get isOnline async {
    try {
      final results = await _connectivity.checkConnectivity();
      _currentOnline = _hasConnection(results);
      return _currentOnline;
    } catch (_) {
      return _currentOnline;
    }
  }

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
