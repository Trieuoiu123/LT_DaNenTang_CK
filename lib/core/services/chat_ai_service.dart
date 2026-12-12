import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/chat_ai_model.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

class ChatAIService {
  final ApiService? _apiService;
  final FirebaseFirestore? _injectedFirestore;

  ChatAIService({
    ApiService? apiService,
    FirebaseFirestore? firestore,
  })  : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null),
        _injectedFirestore = firestore;

  bool get _useFirestore =>
      _injectedFirestore != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  /// Gửi tin nhắn chat đến AI (khi bật Firebase: gợi ý thông minh trực tiếp từ Cloud Firestore `dishes` + `ingredients`)
  Future<ChatAIResponse> sendMessage({
    required String message,
    String? conversationId,
    List<Map<String, dynamic>> history = const [],
  }) async {
    if (_useFirestore) {
      return _answerWithFirestore(
        message: message,
        conversationId: conversationId ?? 'ai_${DateTime.now().millisecondsSinceEpoch}',
      );
    }

    try {
      final body = {
        'message': message,
        if (conversationId != null) 'conversation_id': conversationId,
        if (history.isNotEmpty) 'history': history,
      };

      if (AppConfig.enableApiLogging) {
        AppLogger.info('🔍 [ChatAIService] Sending message (conversationId: $conversationId)');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.post(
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

  Future<ChatAIResponse> _answerWithFirestore({
    required String message,
    required String conversationId,
  }) async {
    try {
      final query = message.trim().toLowerCase();
      final tokens = query
          .split(RegExp(r'[\s,.;!?]+'))
          .where((t) => t.length >= 2)
          .toList();

      final dishSnap = await _firestore.collection('dishes').limit(40).get();
      final ingSnap = await _firestore.collection('ingredients').limit(65).get();
      final stallSnap = await _firestore.collection('stalls').limit(20).get();

      final stallsById = <String, Map<String, dynamic>>{
        for (final doc in stallSnap.docs) doc.id: doc.data(),
      };

      final allDishes = dishSnap.docs.map((d) {
        final raw = Map<String, dynamic>.from(d.data());
        raw['ma_mon_an'] = (raw['ma_mon_an'] ?? d.id).toString();
        return raw;
      }).toList();

      final allIngs = ingSnap.docs.map((d) {
        final raw = Map<String, dynamic>.from(d.data());
        raw['ma_nguyen_lieu'] = (raw['ma_nguyen_lieu'] ?? d.id).toString();
        return raw;
      }).toList();

      List<Map<String, dynamic>> matchedDishes = [];
      List<Map<String, dynamic>> matchedIngs = [];

      if (tokens.isNotEmpty) {
        matchedDishes = allDishes.where((d) {
          final text = '${d['ten_mon_an'] ?? ''} ${d['so_che'] ?? ''}'
              .toLowerCase();
          return tokens.any(text.contains);
        }).toList();

        matchedIngs = allIngs.where((i) {
          final text =
              '${i['ten_nguyen_lieu'] ?? ''} ${i['ten_nhom_nguyen_lieu'] ?? ''}'
                  .toLowerCase();
          return tokens.any(text.contains);
        }).toList();
      }

      if (matchedDishes.isEmpty && allDishes.isNotEmpty) {
        matchedDishes = allDishes.take(3).toList();
      } else {
        matchedDishes = matchedDishes.take(3).toList();
      }

      if (matchedIngs.isEmpty && allIngs.isNotEmpty) {
        matchedIngs = allIngs.take(4).toList();
      } else {
        matchedIngs = matchedIngs.take(4).toList();
      }

      final monAnSuggestions = matchedDishes
          .map((d) => MonAnSuggestion(
                maMonAn: (d['ma_mon_an'] ?? '').toString(),
                tenMonAn: (d['ten_mon_an'] ?? 'Món ngon DNGO').toString(),
                hinhAnh: (d['hinh_anh'] ?? '').toString(),
              ))
          .toList();

      final nguyenLieuSuggestions = matchedIngs.map((i) {
        final maNl = (i['ma_nguyen_lieu'] ?? '').toString();
        final stallId =
            (i['ma_gian_hang'] ?? i['stall_id'] ?? 'GH01').toString();
        final stall = stallsById[stallId];
        final price = (i['gia_cuoi'] ?? i['gia_goc'] ?? 0).toString();
        final donVi = (i['don_vi'] ?? 'Phần').toString();

        return NguyenLieuSuggestion(
          maNguyenLieu: maNl,
          tenNguyenLieu: (i['ten_nguyen_lieu'] ?? '').toString(),
          donVi: donVi,
          dinhLuong: '1',
          hinhAnh: i['hinh_anh']?.toString(),
          gianHangSuggest: GianHangSuggest(
            maGianHang: stallId,
            tenGianHang:
                (stall?['ten_gian_hang'] ?? 'Gian hàng DNGO').toString(),
            viTri: (stall?['vi_tri'] ?? 'Chợ Bến Thành').toString(),
            gia: price,
            donViBan: donVi,
            soLuong: 1,
          ),
          actions: NguyenLieuActions(
            canViewDetail: true,
            canAddToCart: true,
            detailEndpoint: '/api/buyer/nguyen-lieu/$maNl',
            addToCartEndpoint: '/api/buyer/cart/items',
          ),
        );
      }).toList();

      final dishNames =
          monAnSuggestions.map((d) => '• ${d.tenMonAn}').join('\n');
      final ingNames = nguyenLieuSuggestions
          .map((n) => '• ${n.tenNguyenLieu} (${n.gianHangSuggest?.gia ?? ''}đ/${n.donVi ?? 'Phần'})')
          .join('\n');

      final replyText = StringBuffer()
        ..writeln('Chào bạn! Dựa trên nguyên liệu tươi đang có tại chợ DNGO hôm nay:')
        ..writeln()
        ..writeln(monAnSuggestions.isNotEmpty
            ? '🍲 **Gợi ý món ngon:**\n$dishNames'
            : 'Bạn có thể thử khám phá thêm ở mục Món ăn & Nguyên liệu nhé!')
        ..writeln()
        ..writeln(nguyenLieuSuggestions.isNotEmpty
            ? '🥬 **Nguyên liệu tươi gợi ý (bấm + để thêm vào giỏ):**\n$ingNames'
            : '');

      return ChatAIResponse(
        success: true,
        responseType: 'suggestions',
        message: replyText.toString().trim(),
        suggestions: ChatSuggestions(
          monAn: monAnSuggestions,
          nguyenLieu: nguyenLieuSuggestions,
        ),
        conversationId: conversationId,
      );
    } catch (e) {
      AppLogger.warning('⚠️ [ChatAIService] Firestore AI fallback: $e');
      return ChatAIResponse(
        success: true,
        responseType: 'text',
        message:
            'Chào bạn! Hôm nay chợ đang có nhiều nguyên liệu tươi như thịt ba chỉ bò Úc, tôm sú sống, cá hồi và rau củ sạch. Bạn muốn tìm công thức món gì để mình gợi ý nguyên liệu ngay nhé?',
        conversationId: conversationId,
      );
    }
  }
}
