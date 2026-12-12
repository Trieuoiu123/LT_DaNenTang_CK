import '../entities/chat_entities.dart';
import '../repositories/chat_repository.dart';

class GetChatBackendStatusUseCase {
  final ChatRepository _repository;

  const GetChatBackendStatusUseCase(this._repository);

  bool call() => _repository.isBackendReady;
}

class GetChatCurrentUserIdUseCase {
  final ChatRepository _repository;

  const GetChatCurrentUserIdUseCase(this._repository);

  String? call() => _repository.getCurrentUserId();
}

class WatchChatRoomsUseCase {
  final ChatRepository _repository;

  const WatchChatRoomsUseCase(this._repository);

  Stream<List<ChatRoomEntity>> call(String userId) {
    return _repository.watchRooms(userId);
  }
}

class WatchChatMessagesUseCase {
  final ChatRepository _repository;

  const WatchChatMessagesUseCase(this._repository);

  Stream<List<ChatMessageEntity>> call(String roomId) {
    return _repository.watchMessages(roomId);
  }
}

class SendChatMessageParams {
  final String roomId;
  final String senderId;
  final String text;
  final String? imageUrl;
  final Map<String, dynamic>? productCard;

  const SendChatMessageParams({
    required this.roomId,
    required this.senderId,
    required this.text,
    this.imageUrl,
    this.productCard,
  });
}

class SendChatMessageUseCase {
  final ChatRepository _repository;

  const SendChatMessageUseCase(this._repository);

  Future<void> call(SendChatMessageParams params) {
    return _repository.sendMessage(
      roomId: params.roomId,
      senderId: params.senderId,
      text: params.text,
      imageUrl: params.imageUrl,
      productCard: params.productCard,
    );
  }
}
