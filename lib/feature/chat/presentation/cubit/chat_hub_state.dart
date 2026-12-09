import 'package:equatable/equatable.dart';
import '../../domain/entities/chat_entities.dart';

class ChatHubState extends Equatable {
  final bool isBackendReady;
  final bool isLoadingRooms;
  final bool isLoadingMessages;
  final String? currentUserId;
  final List<ChatRoomEntity> rooms;
  final String? selectedRoomId;
  final String? selectedPeerName;
  final List<ChatMessageEntity> messages;
  final String? errorMessage;

  const ChatHubState({
    this.isBackendReady = true,
    this.isLoadingRooms = false,
    this.isLoadingMessages = false,
    this.currentUserId,
    this.rooms = const [],
    this.selectedRoomId,
    this.selectedPeerName,
    this.messages = const [],
    this.errorMessage,
  });

  ChatHubState copyWith({
    bool? isBackendReady,
    bool? isLoadingRooms,
    bool? isLoadingMessages,
    String? currentUserId,
    List<ChatRoomEntity>? rooms,
    String? selectedRoomId,
    bool clearSelectedRoom = false,
    String? selectedPeerName,
    List<ChatMessageEntity>? messages,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatHubState(
      isBackendReady: isBackendReady ?? this.isBackendReady,
      isLoadingRooms: isLoadingRooms ?? this.isLoadingRooms,
      isLoadingMessages: isLoadingMessages ?? this.isLoadingMessages,
      currentUserId: currentUserId ?? this.currentUserId,
      rooms: rooms ?? this.rooms,
      selectedRoomId:
          clearSelectedRoom ? null : (selectedRoomId ?? this.selectedRoomId),
      selectedPeerName:
          clearSelectedRoom ? null : (selectedPeerName ?? this.selectedPeerName),
      messages: messages ?? this.messages,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        isBackendReady,
        isLoadingRooms,
        isLoadingMessages,
        currentUserId,
        rooms,
        selectedRoomId,
        selectedPeerName,
        messages,
        errorMessage,
      ];
}
