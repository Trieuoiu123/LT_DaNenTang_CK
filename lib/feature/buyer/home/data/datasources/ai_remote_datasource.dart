import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../core/error/app_exception.dart';
import '../../../../../core/models/chat_ai_model.dart';
import '../../../../../core/models/llm_chat_models.dart';
import '../../../../../core/services/llm_chatbot_service.dart';
import '../../domain/entities/ai_chat_entity.dart';

/// Remote DataSource cho Trợ lý AI:
/// 1. Ưu tiên gọi Firebase Cloud Function Proxy (`AI_PROXY_URL` qua `--dart-define`) để bảo mật GEMINI_API_KEY trên server.
/// 2. Hoặc gọi trực tiếp Gemini API nếu truyền `GEMINI_API_KEY` qua `--dart-define` khi dev.
/// 3. Cuối cùng fallback sang `LlmChatbotService` (`/chat/chat`).
class AiRemoteDataSource {
  static const String _aiProxyUrl = String.fromEnvironment('AI_PROXY_URL');
  static const String _geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  final Dio _dio;
  final LlmChatbotService _fallbackService;

  AiRemoteDataSource({
    Dio? dio,
    required LlmChatbotService fallbackService,
  })  : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 30),
            )),
        _fallbackService = fallbackService;

  Future<AiReplyEntity> sendMessage({
    required String message,
    String? sessionId,
    List<AiChatHistoryEntity> history = const [],
  }) async {
    try {
      if (_aiProxyUrl.isNotEmpty) {
        return await _sendViaFirebaseProxy(
          message: message,
          sessionId: sessionId,
          history: history,
        );
      }
      if (_geminiApiKey.isNotEmpty) {
        return await _sendViaGeminiDirect(
          message: message,
          sessionId: sessionId,
          history: history,
        );
      }
      return await _sendViaBackendFallback(
        message: message,
        sessionId: sessionId,
        history: history,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<AiReplyEntity> _sendViaFirebaseProxy({
    required String message,
    String? sessionId,
    required List<AiChatHistoryEntity> history,
  }) async {
    String? idToken;
    if (FirebaseBootstrap.isInitialized) {
      idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    }

    final response = await _dio.post(
      _aiProxyUrl,
      data: {
        'message': message,
        if (sessionId != null && sessionId.isNotEmpty) 'conversation_id': sessionId,
        'history': history
            .map((h) => {'role': h.role, 'content': h.content})
            .toList(),
      },
      options: Options(
        headers: {
          if (idToken != null && idToken.isNotEmpty)
            'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
      ),
    );

    final chatResponse = ChatAIResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
    final mapped = LlmChatResponse.fromChatAIResponse(chatResponse);
    return _fromLlmResponse(mapped);
  }

  Future<AiReplyEntity> _sendViaGeminiDirect({
    required String message,
    String? sessionId,
    required List<AiChatHistoryEntity> history,
  }) async {
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey';

    final contents = [
      ...history.map((h) => {
            'role': h.role == 'assistant' ? 'model' : 'user',
            'parts': [
              {'text': h.content}
            ],
          }),
      {
        'role': 'user',
        'parts': [
          {'text': message}
        ],
      },
    ];

    final response = await _dio.post(
      url,
      data: {
        'systemInstruction': {
          'parts': [
            {
              'text':
                  'Bạn là trợ lý đi chợ & đầu bếp thông minh DNGO. Trả lời bằng tiếng Việt và LUÔN trả về JSON: {"response_type":"text"|"suggestions","message":"...","suggestions":{"mon_an":[{"ma_mon_an":"","ten_mon_an":"","hinh_anh":""}],"nguyen_lieu":[{"ma_nguyen_lieu":"","ten_nguyen_lieu":"","don_vi":"","dinh_luong":""}]}}. Khi người dùng hỏi công thức hoặc cách nấu món ăn, trường "message" PHẢI trình bày đầy đủ: Thời gian & khẩu phần, Nguyên liệu định lượng, Sơ chế, và Các bước nấu chi tiết đánh số (Bước 1, Bước 2, Bước 3...).'
            }
          ]
        },
        'contents': contents,
        'generationConfig': {'responseMimeType': 'application/json'},
      },
    );

    final data = response.data as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>? ?? const [];
    final firstText = candidates.isNotEmpty
        ? (candidates.first['content']?['parts']?[0]?['text'] ?? '').toString()
        : '';

    Map<String, dynamic> parsed;
    try {
      parsed = Map<String, dynamic>.from(jsonDecode(firstText) as Map);
    } catch (_) {
      parsed = {'response_type': 'text', 'message': firstText};
    }

    final chatRes = ChatAIResponse.fromJson({
      'success': true,
      'conversation_id': sessionId ?? 'gemini_${DateTime.now().millisecondsSinceEpoch}',
      ...parsed,
    });
    return _fromLlmResponse(LlmChatResponse.fromChatAIResponse(chatRes));
  }

  Future<AiReplyEntity> _sendViaBackendFallback({
    required String message,
    String? sessionId,
    required List<AiChatHistoryEntity> history,
  }) async {
    final res = await _fallbackService.sendMessage(
      message: message,
      sessionId: sessionId,
      history: history
          .map((h) => LlmChatHistoryItem(role: h.role, content: h.content))
          .toList(),
    );
    return _fromLlmResponse(res);
  }

  AiReplyEntity _fromLlmResponse(LlmChatResponse res) {
    return AiReplyEntity(
      reply: res.reply,
      sessionId: res.sessionId,
      responseType: res.responseType,
      dishes: res.dishes
          .map((d) => AiDishEntity(
                id: d.id,
                title: d.title,
                image: d.image,
                raw: d.raw,
              ))
          .toList(),
      shops: res.shops
          .map((s) => AiShopEntity(id: s.id, name: s.name, raw: s.raw))
          .toList(),
      ingredients: res.ingredients
          .map((ing) => AiIngredientEntity(
                id: ing.id,
                name: ing.name,
                unit: ing.unit,
                quantity: ing.quantity,
                imageUrl: ing.imageUrl,
                stallId: ing.shop?.id,
                stallName: ing.shop?.name,
                stallPosition: ing.shop?.raw['vi_tri']?.toString(),
                price: ing.shop?.raw['gia']?.toString(),
                sellUnit: ing.shop?.raw['don_vi_ban']?.toString(),
                stockQuantity: (ing.shop?.raw['so_luong'] as num?)?.toDouble(),
                canAddToCart: ing.canAddToCart,
              ))
          .toList(),
    );
  }

  AppException _mapDioError(DioException e) {
    final status = e.response?.statusCode;
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return TimeoutException(message: 'Yêu cầu AI quá thời gian chờ.');
    }
    if (e.type == DioExceptionType.connectionError) {
      return NetworkException(message: 'Không có kết nối mạng.');
    }
    if (status == 429) {
      return ServerException(
        message: 'Hệ thống AI đang quá tải (429). Vui lòng thử lại sau.',
        statusCode: 429,
      );
    }
    return ServerException(
      message: 'Lỗi máy chủ AI (${status ?? 'unknown'}).',
      statusCode: status,
    );
  }
}
