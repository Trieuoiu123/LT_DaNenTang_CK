import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/dependency/injection.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/usecases/chat_usecases.dart';
import 'chat_hub_state.dart';

class ChatHubCubit extends Cubit<ChatHubState> {
  final GetChatBackendStatusUseCase _getBackendStatusUseCase;
  final GetChatCurrentUserIdUseCase _getCurrentUserIdUseCase;
  final WatchChatRoomsUseCase _watchRoomsUseCase;
  final WatchChatMessagesUseCase _watchMessagesUseCase;
  final SendChatMessageUseCase _sendMessageUseCase;
  final ChatRepository? _chatRepository;

  StreamSubscription<List<ChatRoomEntity>>? _roomsSub;
  StreamSubscription<List<ChatMessageEntity>>? _messagesSub;

  ChatHubCubit({
    GetChatBackendStatusUseCase? getBackendStatusUseCase,
    GetChatCurrentUserIdUseCase? getCurrentUserIdUseCase,
    WatchChatRoomsUseCase? watchRoomsUseCase,
    WatchChatMessagesUseCase? watchMessagesUseCase,
    SendChatMessageUseCase? sendMessageUseCase,
    ChatRepository? chatRepository,
  })  : _getBackendStatusUseCase =
            getBackendStatusUseCase ?? getIt<GetChatBackendStatusUseCase>(),
        _getCurrentUserIdUseCase =
            getCurrentUserIdUseCase ?? getIt<GetChatCurrentUserIdUseCase>(),
        _watchRoomsUseCase =
            watchRoomsUseCase ?? getIt<WatchChatRoomsUseCase>(),
        _watchMessagesUseCase =
            watchMessagesUseCase ?? getIt<WatchChatMessagesUseCase>(),
        _sendMessageUseCase =
            sendMessageUseCase ?? getIt<SendChatMessageUseCase>(),
        _chatRepository = chatRepository ??
            (isDependencyRegistered<ChatRepository>()
                ? getIt<ChatRepository>()
                : null),
        super(const ChatHubState());

  void initialize() {
    final ready = _getBackendStatusUseCase();
    final uid = _getCurrentUserIdUseCase();

    if (!ready) {
      emit(state.copyWith(isBackendReady: false, clearError: true));
      return;
    }

    if (uid == null || uid.isEmpty) {
      emit(state.copyWith(
        isBackendReady: true,
        currentUserId: null,
        clearError: true,
      ));
      return;
    }

    emit(state.copyWith(
      isBackendReady: true,
      isLoadingRooms: true,
      currentUserId: uid,
      clearError: true,
    ));

    _roomsSub?.cancel();
    _roomsSub = _watchRoomsUseCase(uid).listen(
      (rooms) {
        if (!isClosed) {
          emit(state.copyWith(
            isLoadingRooms: false,
            rooms: rooms,
            clearError: true,
          ));
        }
      },
      onError: (Object error) {
        if (!isClosed) {
          emit(state.copyWith(
            isLoadingRooms: false,
            errorMessage: 'Không thể tải cuộc trò chuyện: $error',
          ));
        }
      },
    );
  }

  void selectRoom(ChatRoomEntity room) {
    emit(state.copyWith(
      selectedRoomId: room.roomId,
      selectedPeerName: room.peerName,
      isLoadingMessages: true,
      messages: const [],
      clearError: true,
    ));

    _messagesSub?.cancel();
    _messagesSub = _watchMessagesUseCase(room.roomId).listen(
      (messages) {
        if (!isClosed) {
          emit(state.copyWith(
            isLoadingMessages: false,
            messages: messages,
            clearError: true,
          ));
        }
      },
      onError: (Object error) {
        if (!isClosed) {
          emit(state.copyWith(
            isLoadingMessages: false,
            errorMessage: 'Không thể tải tin nhắn: $error',
          ));
        }
      },
    );
  }

  void exitRoom() {
    _messagesSub?.cancel();
    _messagesSub = null;
    emit(state.copyWith(
      clearSelectedRoom: true,
      messages: const [],
      isLoadingMessages: false,
      clearError: true,
    ));
  }

  Future<void> openStallConversation({
    required String stallId,
    required String stallName,
    String? sellerUid,
    Map<String, dynamic>? initialProductCard,
  }) async {
    if (_chatRepository == null) return;
    try {
      final room = await _chatRepository.openOrCreateStallRoom(
        stallId: stallId,
        stallName: stallName,
        sellerUid: sellerUid,
        initialProductCard: initialProductCard,
      );
      if (!isClosed) {
        selectRoom(room);
      }
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: 'Không thể mở chat với sạp: $e'));
      }
    }
  }

  Future<void> sendMessage(
    String text, {
    String? imageUrl,
    Map<String, dynamic>? productCard,
  }) async {
    final trimmed = text.trim();
    final roomId = state.selectedRoomId;
    final uid = state.currentUserId;
    if ((trimmed.isEmpty && (imageUrl == null || imageUrl.isEmpty)) ||
        roomId == null ||
        uid == null) {
      return;
    }

    try {
      await _sendMessageUseCase(
        SendChatMessageParams(
          roomId: roomId,
          senderId: uid,
          text: trimmed.isNotEmpty ? trimmed : '[Hình ảnh]',
          imageUrl: imageUrl,
          productCard: productCard,
        ),
      );
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: 'Không thể gửi tin nhắn: $e'));
      }
    }
  }

  @override
  Future<void> close() async {
    await _roomsSub?.cancel();
    await _messagesSub?.cancel();
    return super.close();
  }
}
