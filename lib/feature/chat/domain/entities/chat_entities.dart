/// Thực thể phòng trò chuyện giữa Người mua và Người bán.
class ChatRoomEntity {
  final String roomId;
  final String peerName;
  final String lastMessage;
  final DateTime? updatedAt;
  final List<String> participants;

  const ChatRoomEntity({
    required this.roomId,
    required this.peerName,
    required this.lastMessage,
    this.updatedAt,
    this.participants = const [],
  });
}

/// Thực thể tin nhắn trong phòng trò chuyện.
class ChatMessageEntity {
  final String id;
  final String roomId;
  final String senderId;
  final String text;
  final String? imageUrl;
  final Map<String, dynamic>? productCard;
  final DateTime? createdAt;
  final bool isPendingSync;

  const ChatMessageEntity({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.text,
    this.imageUrl,
    this.productCard,
    this.createdAt,
    this.isPendingSync = false,
  });
}
