import '../../../../core/config/firebase_bootstrap.dart';
import '../../../../core/offline/connectivity_service.dart';
import '../../../../core/offline/local_database_service.dart';
import '../../../../core/offline/sync_manager.dart';
import '../../../../core/services/auth/auth_service.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/firebase_chat_datasource.dart';

/// Triển khai `ChatRepository` kết hợp Cloud Firestore, cache cục bộ và SyncQueue offline.
class ChatRepositoryImpl implements ChatRepository {
  final FirebaseChatDataSource? _firebaseDataSource;
  final LocalDatabaseService _localDb;
  final ConnectivityService _connectivityService;
  final AuthService? _authService;
  final SyncManager? _syncManager;
  final bool Function()? _isFirebaseReady;
  String? _cachedUserId;

  ChatRepositoryImpl({
    FirebaseChatDataSource? firebaseDataSource,
    required LocalDatabaseService localDb,
    required ConnectivityService connectivityService,
    AuthService? authService,
    SyncManager? syncManager,
    bool Function()? isFirebaseReady,
  })  : _firebaseDataSource = firebaseDataSource,
        _localDb = localDb,
        _connectivityService = connectivityService,
        _authService = authService,
        _syncManager = syncManager,
        _isFirebaseReady = isFirebaseReady;

  @override
  bool get isBackendReady =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseDataSource != null;

  @override
  String? getCurrentUserId() {
    if (isBackendReady) {
      final fbUid = _firebaseDataSource?.getCurrentUserId();
      if (fbUid != null && fbUid.isNotEmpty) {
        _cachedUserId = fbUid;
        return fbUid;
      }
    }
    return _cachedUserId;
  }

  /// Chủ động nạp userId từ AuthService nếu chưa có từ FirebaseAuth sync.
  Future<String?> resolveCurrentUserId() async {
    final direct = getCurrentUserId();
    if (direct != null && direct.isNotEmpty) return direct;
    final fromStorage = await _authService?.getBuyerId();
    _cachedUserId = fromStorage;
    return fromStorage;
  }

  @override
  Stream<List<ChatRoomEntity>> watchRooms(String userId) async* {
    final cached = await _readCachedRooms(userId);
    if (cached.isNotEmpty) {
      yield cached;
    }

    if (!isBackendReady) {
      if (cached.isEmpty) yield const [];
      return;
    }

    final online = await _connectivityService.isOnline;
    if (!online) {
      if (cached.isEmpty) yield const [];
      return;
    }

    await for (final rooms in _firebaseDataSource!.watchRooms(userId)) {
      await _cacheRooms(userId, rooms);
      yield rooms;
    }
  }

  @override
  Stream<List<ChatMessageEntity>> watchMessages(String roomId) async* {
    final cached = await _readCachedMessages(roomId);
    if (cached.isNotEmpty) {
      yield cached;
    }

    if (!isBackendReady) {
      if (cached.isEmpty) yield const [];
      return;
    }

    final online = await _connectivityService.isOnline;
    if (!online) {
      if (cached.isEmpty) yield const [];
      return;
    }

    await for (final messages in _firebaseDataSource!.watchMessages(roomId)) {
      await _cacheMessages(roomId, messages);
      yield messages;
    }
  }

  @override
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final online = await _connectivityService.isOnline;
    if (!online || !isBackendReady) {
      final pendingId = 'pending_${DateTime.now().millisecondsSinceEpoch}';
      final existing = await _readCachedMessages(roomId);
      final updated = [
        ...existing,
        ChatMessageEntity(
          id: pendingId,
          roomId: roomId,
          senderId: senderId,
          text: trimmed,
          createdAt: DateTime.now(),
          isPendingSync: true,
        ),
      ];
      await _cacheMessages(roomId, updated);
      await _localDb.enqueueSyncOperation(
        entityType: 'chat_message',
        entityId: '$roomId:$pendingId',
        operation: 'create',
        payload: {
          'roomId': roomId,
          'senderId': senderId,
          'text': trimmed,
        },
      );
      await _syncManager?.refreshPendingCount(isOnlineOverride: online);
      return;
    }

    await _firebaseDataSource!.sendMessage(
      roomId: roomId,
      senderId: senderId,
      text: trimmed,
    );
  }

  Future<void> _cacheRooms(String userId, List<ChatRoomEntity> rooms) async {
    await _localDb.putCache(
      key: 'chat_rooms_$userId',
      collection: 'chat_rooms',
      payload: {
        'items': rooms
            .map((r) => {
                  'roomId': r.roomId,
                  'peerName': r.peerName,
                  'lastMessage': r.lastMessage,
                  'updatedAt': r.updatedAt?.toIso8601String(),
                  'participants': r.participants,
                })
            .toList(),
      },
    );
  }

  Future<List<ChatRoomEntity>> _readCachedRooms(String userId) async {
    final raw = await _localDb.getCache('chat_rooms_$userId');
    final items = raw?['items'];
    if (items is! List) return const [];
    return items.whereType<Map>().map((m) {
      return ChatRoomEntity(
        roomId: (m['roomId'] ?? '').toString(),
        peerName: (m['peerName'] ?? 'Gian hàng').toString(),
        lastMessage: (m['lastMessage'] ?? '').toString(),
        updatedAt: DateTime.tryParse(m['updatedAt']?.toString() ?? ''),
        participants: (m['participants'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
    }).toList();
  }

  Future<void> _cacheMessages(
    String roomId,
    List<ChatMessageEntity> messages,
  ) async {
    await _localDb.putCache(
      key: 'chat_messages_$roomId',
      collection: 'chat_messages',
      payload: {
        'items': messages
            .map((m) => {
                  'id': m.id,
                  'roomId': m.roomId,
                  'senderId': m.senderId,
                  'text': m.text,
                  'createdAt': m.createdAt?.toIso8601String(),
                  'isPendingSync': m.isPendingSync,
                })
            .toList(),
      },
    );
  }

  Future<List<ChatMessageEntity>> _readCachedMessages(String roomId) async {
    final raw = await _localDb.getCache('chat_messages_$roomId');
    final items = raw?['items'];
    if (items is! List) return const [];
    return items.whereType<Map>().map((m) {
      return ChatMessageEntity(
        id: (m['id'] ?? '').toString(),
        roomId: (m['roomId'] ?? roomId).toString(),
        senderId: (m['senderId'] ?? '').toString(),
        text: (m['text'] ?? '').toString(),
        createdAt: DateTime.tryParse(m['createdAt']?.toString() ?? ''),
        isPendingSync: m['isPendingSync'] == true,
      );
    }).toList();
  }
}
