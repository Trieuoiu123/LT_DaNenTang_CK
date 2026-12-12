import '../entities/chat_entities.dart';

/// Repository trừu tượng cho tính năng nhắn tin Người mua <-> Người bán.
abstract interface class ChatRepository {
  bool get isBackendReady;

  String? getCurrentUserId();

  Stream<List<ChatRoomEntity>> watchRooms(String userId);

  Stream<List<ChatMessageEntity>> watchMessages(String roomId);

  Future<ChatRoomEntity> openOrCreateStallRoom({
    required String stallId,
    required String stallName,
    String? sellerUid,
    Map<String, dynamic>? initialProductCard,
  });

  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String text,
    String? imageUrl,
    Map<String, dynamic>? productCard,
  });
}
