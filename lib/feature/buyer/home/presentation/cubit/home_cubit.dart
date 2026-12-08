import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'home_state.dart';
import '../../../../../core/dependency/injection.dart';
import '../../../../../core/error/app_exception.dart';
import '../../../../../core/models/llm_chat_models.dart';
import '../../../../../core/services/auth/auth_service.dart';
import '../../../../../core/services/llm_chatbot_service.dart';
import '../../domain/entities/ai_chat_entity.dart';
import '../../domain/usecases/send_ai_message_usecase.dart';

/// Cubit quản lý state cho Home Screen & Trợ lý AI
class HomeCubit extends Cubit<HomeState> {
  final SendAiMessageUseCase? _sendAiMessageUseCase;
  final LlmChatbotService? _llmService;
  final AuthService? _authService;
  String? _lastFailedMessage;

  HomeCubit({
    SendAiMessageUseCase? sendAiMessageUseCase,
    LlmChatbotService? llmService,
    AuthService? authService,
  })  : _sendAiMessageUseCase = sendAiMessageUseCase ??
            (isDependencyRegistered<SendAiMessageUseCase>()
                ? getIt<SendAiMessageUseCase>()
                : null),
        _llmService = llmService ??
            (sendAiMessageUseCase == null &&
                    isDependencyRegistered<LlmChatbotService>()
                ? getIt<LlmChatbotService>()
                : null),
        _authService = authService ??
            (isDependencyRegistered<AuthService>() ? getIt<AuthService>() : null),
        super(const HomeState());

  /// Khởi tạo màn hình home với tin nhắn chào mừng
  Future<void> initializeHome() async {
    String userName = 'bạn';
    try {
      final userData = await _authService?.getUserData();
      if (userData != null && userData.tenDangNhap.isNotEmpty) {
        userName = userData.tenDangNhap;
      }
    } catch (_) {}

    final welcomeMessage = ChatMessage(
      message: 'Chào buổi sáng $userName, bạn muốn nấu món gì hôm nay?',
      isBot: true,
      timestamp: DateTime.now(),
    );

    emit(state.copyWith(
      userName: userName,
      chatMessages: [welcomeMessage],
    ));
  }

  /// Gửi tin nhắn từ người dùng
  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    final userMessage = ChatMessage(
      message: message,
      isBot: false,
      timestamp: DateTime.now(),
    );

    final updatedMessages = [...state.chatMessages, userMessage];
    emit(state.copyWith(
      chatMessages: updatedMessages,
      isTyping: true,
      errorMessage: null,
    ));

    await _sendToAI(message);
  }

  /// Thử gửi lại tin nhắn AI vừa bị lỗi
  Future<void> retryLastMessage([String? explicitMessage]) async {
    final target = explicitMessage ?? _lastFailedMessage;
    if (target == null || target.trim().isEmpty) return;

    final filtered = state.chatMessages.where((m) => !m.isError).toList();
    emit(state.copyWith(
      chatMessages: filtered,
      isTyping: true,
      errorMessage: null,
    ));
    await _sendToAI(target);
  }

  Future<void> _sendToAI(String message) async {
    try {
      final historyItems = state.history;
      late final String replyText;
      late final String sessionId;
      late final List<MonAnSuggestion>? monAnSuggestions;
      late final List<NguyenLieuSuggestion>? nguyenLieuSuggestions;
      String? hintText;

      if (_sendAiMessageUseCase != null) {
        final aiReply = await _sendAiMessageUseCase(SendAiMessageParams(
          message: message,
          sessionId: state.conversationId,
          history: historyItems
              .map((h) => AiChatHistoryEntity(role: h.role, content: h.content))
              .toList(),
        ));
        replyText = aiReply.reply;
        sessionId = aiReply.sessionId;
        monAnSuggestions = aiReply.dishes.isNotEmpty
            ? aiReply.dishes
                .map((dish) => MonAnSuggestion(
                      maMonAn: (dish.raw['dish_id'] ??
                              dish.raw['ma_mon_an'] ??
                              dish.id)
                          .toString(),
                      tenMonAn: dish.title,
                      hinhAnh: (dish.raw['image'] ??
                              dish.raw['hinh_anh'] ??
                              dish.image)
                          .toString(),
                    ))
                .toList()
            : null;
        nguyenLieuSuggestions = aiReply.ingredients.isNotEmpty
            ? aiReply.ingredients
                .map((ing) => NguyenLieuSuggestion(
                      maNguyenLieu: ing.id,
                      tenNguyenLieu: ing.name,
                      donVi: ing.unit,
                      dinhLuong: ing.quantity,
                      hinhAnh: ing.imageUrl,
                      gianHangSuggest:
                          ing.stallId != null && ing.stallId!.isNotEmpty
                              ? GianHangSuggest(
                                  maGianHang: ing.stallId!,
                                  tenGianHang: ing.stallName ?? '',
                                  viTri: ing.stallPosition ?? '',
                                  gia: ing.price ?? '0',
                                  donViBan: ing.sellUnit ?? ing.unit ?? '',
                                  soLuong: ing.stockQuantity ?? 1.0,
                                )
                              : null,
                      canAddToCart: ing.canAddToCart,
                    ))
                .toList()
            : null;
        hintText = aiReply.shops.isNotEmpty
            ? 'Tìm thấy ${aiReply.shops.length} gian hàng'
            : null;
      } else if (_llmService != null) {
        final response = await _llmService.sendMessage(
          message: message,
          sessionId: state.conversationId,
          history: historyItems,
        );
        replyText = response.reply;
        sessionId = response.sessionId;
        monAnSuggestions = response.dishes.isNotEmpty
            ? response.dishes
                .map((dish) => MonAnSuggestion(
                      maMonAn: (dish.raw['dish_id'] ??
                              dish.raw['ma_mon_an'] ??
                              dish.id)
                          .toString(),
                      tenMonAn: dish.title,
                      hinhAnh: (dish.raw['image'] ??
                              dish.raw['hinh_anh'] ??
                              dish.image)
                          .toString(),
                    ))
                .toList()
            : null;
        nguyenLieuSuggestions = response.ingredients.isNotEmpty
            ? response.ingredients
                .map((ing) => NguyenLieuSuggestion(
                      maNguyenLieu: ing.id,
                      tenNguyenLieu: ing.name,
                      donVi: ing.unit,
                      dinhLuong: ing.quantity,
                      hinhAnh: ing.imageUrl,
                      gianHangSuggest: ing.shop != null
                          ? GianHangSuggest(
                              maGianHang: ing.shop!.id,
                              tenGianHang: ing.shop!.name,
                              viTri: (ing.shop!.raw['vi_tri'] ?? '').toString(),
                              gia: (ing.shop!.raw['gia'] ?? '0').toString(),
                              donViBan:
                                  (ing.shop!.raw['don_vi_ban'] ?? ing.unit ?? '')
                                      .toString(),
                              soLuong:
                                  (ing.shop!.raw['so_luong'] as num?)?.toDouble() ??
                                      1.0,
                            )
                          : null,
                      canAddToCart: ing.canAddToCart,
                    ))
                .toList()
            : null;
        hintText = response.shops.isNotEmpty
            ? 'Tìm thấy ${response.shops.length} gian hàng'
            : null;
      } else {
        throw ServerException(message: 'Chưa khởi tạo dịch vụ AI.');
      }

      if (isClosed) return;
      _lastFailedMessage = null;

      final hasSuggestions =
          (monAnSuggestions != null && monAnSuggestions.isNotEmpty) ||
              (nguyenLieuSuggestions != null &&
                  nguyenLieuSuggestions.isNotEmpty);

      final botMessage = ChatMessage(
        message: replyText.isNotEmpty
            ? replyText
            : 'Mình chưa có dữ liệu phù hợp, bạn thử nói rõ hơn nhé.',
        isBot: true,
        timestamp: DateTime.now(),
        responseType: hasSuggestions ? 'suggestions' : 'text',
        monAnSuggestions: monAnSuggestions,
        nguyenLieuSuggestions: nguyenLieuSuggestions,
        hint: hintText,
      );

      final updatedHistory = [
        ...historyItems,
        LlmChatHistoryItem(role: 'user', content: message),
        LlmChatHistoryItem(role: 'assistant', content: replyText),
      ];

      emit(state.copyWith(
        chatMessages: [...state.chatMessages, botMessage],
        isTyping: false,
        conversationId:
            sessionId.isNotEmpty ? sessionId : state.conversationId,
        history: updatedHistory,
      ));
    } catch (e) {
      debugPrint('❌ Error sending message to LLM: $e');
      if (isClosed) return;

      _lastFailedMessage = message;
      final readableError = _classifyAiError(e);

      final errorMessage = ChatMessage(
        message: readableError,
        isBot: true,
        timestamp: DateTime.now(),
        isError: true,
        retryMessage: message,
      );

      emit(state.copyWith(
        chatMessages: [...state.chatMessages, errorMessage],
        isTyping: false,
        errorMessage: readableError,
      ));
    }
  }

  String _classifyAiError(Object error) {
    if (error is NetworkException) {
      return error.message;
    }
    if (error is TimeoutException) {
      return 'Trợ lý AI phản hồi quá lâu. Vui lòng thử lại.';
    }
    if (error is ServerException && error.statusCode == 429) {
      return 'Hệ thống AI đang quá tải (429). Vui lòng đợi giây lát rồi thử lại.';
    }
    return 'Không thể kết nối trợ lý AI. Vui lòng thử lại.';
  }

  void selectOption(ChatOption option) {
    sendMessage(option.label);
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void performSearch() {
    if (state.searchQuery.trim().isNotEmpty) {
      sendMessage(state.searchQuery);
      emit(state.copyWith(searchQuery: ''));
    }
  }

  void changeBottomNavIndex(int index) {
    emit(state.copyWith(selectedBottomNavIndex: index));
  }

  void addToCart() {
    emit(state.copyWith(cartItemCount: state.cartItemCount + 1));
  }
}
