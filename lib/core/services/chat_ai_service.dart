import '../config/app_config.dart';
import '../dependency/injection.dart';
import '../models/chat_ai_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

class ChatAIService {
  final ApiService _apiService;

  ChatAIService({ApiService? apiService})
      : _apiService = apiService ?? getIt<ApiService>();

  /// Gửi tin nhắn chat đến AI (bao gồm history ngữ cảnh hội thoại)
  Future<ChatAIResponse> sendMessage({
    required String message,
    String? conversationId,
    List<Map<String, dynamic>> history = const [],
  }) async {
    try {
      final body = {
        'message': message,
        if (conversationId != null) 'conversation_id': conversationId,
        if (history.isNotEmpty) 'history': history,
      };

      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [ChatAIService] Sending message (conversationId: $conversationId)');
      }

      final response = await _apiService.dio.post(
        '/chat/chat',
        data: body,
      );

      final result = ChatAIResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (AppConfig.enableApiLogging) {
        AppLogger.info('✅ [ChatAIService] Chat response received: ${result.conversationId}');
      }
      return result;
    } catch (e) {
      AppLogger.error('❌ [ChatAIService] Error', e);
      rethrow;
    }
  }
}
