import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/chat_ai_model.dart';
import '../utils/app_logger.dart';
import '../utils/price_formatter.dart';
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

  /// Phân tích ngân sách (VNĐ) từ câu hỏi tiếng Việt (vd: "150k", "dưới 200 nghìn", "120.000đ").
  static int? extractBudgetVnd(String query) {
    final normalized = query.toLowerCase();

    final trMatch = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:tr|triệu|trieu)\b',
    ).firstMatch(normalized);
    if (trMatch != null) {
      final val = double.tryParse(trMatch.group(1)!.replaceAll(',', '.'));
      if (val != null && val > 0) return (val * 1000000).round();
    }

    final kMatch = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(?:k|nghìn|nghin|ngàn|ngan)\b',
    ).firstMatch(normalized);
    if (kMatch != null) {
      final val = double.tryParse(kMatch.group(1)!.replaceAll(',', '.'));
      if (val != null && val > 0) return (val * 1000).round();
    }

    final dotMatch = RegExp(r'(\d{1,3}(?:[.,]\d{3})+)').firstMatch(normalized);
    if (dotMatch != null) {
      final digits = dotMatch.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final val = int.tryParse(digits);
      if (val != null && val >= 10000) return val;
    }

    final plainMatch = RegExp(r'\b(\d{5,7})\b').firstMatch(normalized);
    if (plainMatch != null) {
      return int.tryParse(plainMatch.group(1)!);
    }

    return null;
  }

  /// Phân tích số người ăn từ câu hỏi (vd: "4 người", "2 suất", "gia đình").
  static int? extractServings(String query) {
    final normalized = query.toLowerCase();
    final match = RegExp(
      r'(\d{1,2})\s*(?:người|nguoi|suất|suat|khẩu phần|khau phan|phần|phan)',
    ).firstMatch(normalized);
    if (match != null) {
      final count = int.tryParse(match.group(1)!);
      if (count != null && count >= 1 && count <= 20) return count;
    }
    if (normalized.contains('gia đình') || normalized.contains('gia dinh')) {
      return 4;
    }
    return null;
  }

  /// Nhận diện mục tiêu bữa ăn: 'giam_can', 'an_chay', 'lau_tiec', 'nhanh'.
  static String? detectDietaryGoal(String query) {
    final q = query.toLowerCase();
    if (_containsAny(q, const [
      'giảm cân',
      'giam can',
      'healthy',
      'eat clean',
      'ít dầu',
      'it dau',
      'salad',
      'ức gà',
      'uc ga',
      'calo',
    ])) {
      return 'giam_can';
    }
    if (_containsAny(q, const [
      'ăn chay',
      'an chay',
      'đồ chay',
      'do chay',
      'thuần chay',
      'thanh đạm',
    ])) {
      return 'an_chay';
    }
    if (_containsAny(q, const [
      'lẩu',
      'lau',
      'tiệc',
      'tiec',
      'cuối tuần',
      'cuoi tuan',
      'nướng',
      'nuong',
    ])) {
      return 'lau_tiec';
    }
    if (_containsAny(q, const [
      'nhanh',
      '15 phút',
      '15 phut',
      'bận rộn',
      'ban ron',
      'đơn giản',
      'don gian',
    ])) {
      return 'nhanh';
    }
    return null;
  }

  static bool _containsAny(String source, List<String> terms) =>
      terms.any(source.contains);

  static const Set<String> _vietnameseStopWords = {
    'minh',
    'toi',
    'ban',
    'em',
    'anh',
    'chi',
    'co',
    'muon',
    'nau',
    'lam',
    'mon',
    'cach',
    'huong',
    'dan',
    'goi',
    'y',
    'cho',
    'voi',
    'hom',
    'nay',
    'ngay',
    'mua',
    'nguyen',
    'lieu',
    'nhe',
    'nha',
    'duoc',
    'khong',
    'gi',
    'nao',
    'thu',
    'thuc',
    'don',
    'bua',
    'can',
    'tim',
    'tinh',
    'toan',
    'tu',
    'van',
    've',
    'cua',
    'nguoi',
    'suat',
    'phan',
    'duoi',
    'khoang',
  };

  /// Chuẩn hóa tiếng Việt có dấu -> không dấu, chữ thường để khớp từ khóa chính xác.
  static String normalizeVietnamese(String input) {
    final s = input.toLowerCase();
    const replacements = <String, String>{
      'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
      'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
      'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
      'đ': 'd',
      'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
      'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
      'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
      'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
      'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
      'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
      'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
      'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
      'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
    };
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      buf.write(replacements[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Trích xuất danh sách từ khóa có nghĩa (bỏ stop-word hội thoại và số ngân sách).
  static List<String> extractMeaningfulTokens(String query) {
    final normalized = normalizeVietnamese(query);
    return normalized
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) =>
            t.length >= 2 &&
            !_vietnameseStopWords.contains(t) &&
            !RegExp(r'^\d+k?$').hasMatch(t))
        .toList();
  }

  /// Gửi tin nhắn chat đến AI: ưu tiên Gemini Proxy backend (khi đang chạy local/dev),
  /// sau đó tự động trả lời thông minh trực tiếp từ Cloud Firestore (`dishes` + `ingredients`).
  Future<ChatAIResponse> sendMessage({
    required String message,
    String? conversationId,
    List<Map<String, dynamic>> history = const [],
  }) async {
    if (_injectedFirestore == null && kDebugMode) {
      final proxyReply = await _tryLocalGeminiProxy(
        message: message,
        conversationId: conversationId,
        history: history,
      );
      if (proxyReply != null) {
        return proxyReply;
      }
    }

    if (_useFirestore) {
      return _answerWithFirestore(
        message: message,
        conversationId:
            conversationId ?? 'ai_${DateTime.now().millisecondsSinceEpoch}',
      );
    }

    try {
      final body = {
        'message': message,
        if (conversationId != null) 'conversation_id': conversationId,
        if (history.isNotEmpty) 'history': history,
      };

      if (AppConfig.enableApiLogging) {
        AppLogger.info(
          '🔍 [ChatAIService] Sending message (conversationId: $conversationId)',
        );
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
        AppLogger.info(
          '✅ [ChatAIService] Chat response received: ${result.conversationId}',
        );
      }
      return result;
    } catch (e) {
      AppLogger.error('❌ [ChatAIService] Error', e);
      rethrow;
    }
  }

  Future<ChatAIResponse?> _tryLocalGeminiProxy({
    required String message,
    String? conversationId,
    List<Map<String, dynamic>> history = const [],
  }) async {
    try {
      final cleanDio = Dio(
        BaseOptions(
          baseUrl: AppConfig.baseUrl,
          connectTimeout: const Duration(seconds: 2),
          receiveTimeout: const Duration(seconds: 20),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
      final response = await cleanDio.post(
        '/chat/chat',
        data: {
          'message': message,
          if (conversationId != null) 'conversation_id': conversationId,
          if (history.isNotEmpty) 'history': history,
        },
      );
      if (response.data is Map) {
        final parsed = ChatAIResponse.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
        if (parsed.success && parsed.message.trim().isNotEmpty) {
          return parsed;
        }
      }
    } catch (e) {
      AppLogger.warning('⚠️ [ChatAIService] Local AI proxy fallback: $e');
    }
    return null;
  }

  Future<ChatAIResponse> _answerWithFirestore({
    required String message,
    required String conversationId,
  }) async {
    try {
      final query = message.trim().toLowerCase();
      final budgetVnd = extractBudgetVnd(query);
      final servings = extractServings(query);
      final goal = detectDietaryGoal(query);
      final meaningfulTokens = extractMeaningfulTokens(query);
      final cleanPhrase = meaningfulTokens.join(' ');

      final dishSnap = await _firestore.collection('dishes').limit(40).get();
      final ingSnap =
          await _firestore.collection('ingredients').limit(65).get();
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

      final ingsById = <String, Map<String, dynamic>>{
        for (final i in allIngs) (i['ma_nguyen_lieu'] ?? '').toString(): i,
      };

      final scoredDishes = allDishes.map((d) {
        final normName = normalizeVietnamese((d['ten_mon_an'] ?? '').toString());
        final normBody = normalizeVietnamese(
          '${d['so_che'] ?? ''} ${d['cach_thuc_hien'] ?? d['cach_lam'] ?? ''} ${d['cach_dung'] ?? ''}',
        );

        var score = 0;
        if (cleanPhrase.length >= 3 && normName.contains(cleanPhrase)) {
          score += 30;
        }
        for (var idx = 0; idx + 1 < meaningfulTokens.length; idx++) {
          final bigram = '${meaningfulTokens[idx]} ${meaningfulTokens[idx + 1]}';
          if (normName.contains(bigram)) {
            score += 14;
          }
        }
        for (final tok in meaningfulTokens) {
          if (normName.contains(tok)) {
            score += 8;
          } else if (normBody.contains(tok)) {
            score += 2;
          }
        }

        final combined = '$normName $normBody';
        if (goal == 'giam_can' &&
            _containsAny(combined, ['ga', 'ca', 'rau', 'canh', 'hap', 'luoc', 'salad'])) {
          score += 4;
        } else if (goal == 'an_chay' &&
            _containsAny(combined, ['rau', 'dau', 'nam', 'chay', 'cu', 'canh'])) {
          score += 4;
        } else if (goal == 'lau_tiec' &&
            _containsAny(combined, ['lau', 'nuong', 'bo', 'tom', 'hai san', 'nam'])) {
          score += 4;
        } else if (goal == 'nhanh' &&
            _containsAny(combined, ['xao', 'trung', 'canh', 'chien', 'luoc'])) {
          score += 3;
        }
        return (item: d, score: score);
      }).toList()
        ..sort((a, b) => b.score.compareTo(a.score));

      final bestDishScore = scoredDishes.isNotEmpty ? scoredDishes.first.score : 0;
      final isSpecificDishQuery = bestDishScore >= 8 && budgetVnd == null;

      final matchedDishes = (scoredDishes.any((e) => e.score > 0)
              ? scoredDishes.where((e) =>
                  isSpecificDishQuery
                      ? e.score >= (bestDishScore * 0.45).floor() && e.score > 0
                      : e.score > 0)
              : scoredDishes)
          .take(3)
          .map((e) => e.item)
          .toList();

      List<Map<String, dynamic>> matchedIngs = [];
      final ingredientQtyOverrides = <String, ({String qty, String unit})>{};
      double estimatedTotal = 0;

      if (isSpecificDishQuery && matchedDishes.isNotEmpty) {
        final primaryDish = matchedDishes.first;
        final rawDishIngs = primaryDish['nguyen_lieu'];
        if (rawDishIngs is List) {
          for (final entry in rawDishIngs) {
            if (entry is! Map) continue;
            final id = (entry['ma_nguyen_lieu'] ?? '').toString();
            if (id.isEmpty) continue;
            final qty = (entry['dinh_luong'] ?? entry['so_luong'] ?? '1').toString();
            final unit = (entry['don_vi'] ?? 'Phần').toString();
            ingredientQtyOverrides[id] = (qty: qty, unit: unit);

            final catalogIng = ingsById[id];
            if (catalogIng != null) {
              matchedIngs.add(catalogIng);
              estimatedTotal +=
                  _parseNum(catalogIng['gia_cuoi'] ?? catalogIng['gia_goc']);
            }
          }
        }
        if (matchedIngs.isEmpty && primaryDish['nguyen_lieu_ids'] is List) {
          for (final rawId in (primaryDish['nguyen_lieu_ids'] as List)) {
            final catalogIng = ingsById[rawId.toString()];
            if (catalogIng != null) {
              matchedIngs.add(catalogIng);
              estimatedTotal +=
                  _parseNum(catalogIng['gia_cuoi'] ?? catalogIng['gia_goc']);
            }
          }
        }
      }

      if (matchedIngs.isEmpty) {
        final preferredIngIds = <String>{};
        for (final d in matchedDishes) {
          final ids = d['nguyen_lieu_ids'];
          if (ids is List) {
            for (final id in ids) {
              preferredIngIds.add(id.toString());
            }
          }
        }

        final scoredIngs = allIngs.map((i) {
          final id = (i['ma_nguyen_lieu'] ?? '').toString();
          final normText = normalizeVietnamese(
            '${i['ten_nguyen_lieu'] ?? ''} ${i['ten_nhom_nguyen_lieu'] ?? ''}',
          );
          var score = meaningfulTokens.where(normText.contains).length * 4;
          if (preferredIngIds.contains(id)) {
            score += 5;
          }
          if (goal == 'giam_can') {
            if (_containsAny(normText, ['uc ga', 'ca hoi', 'ca', 'rau', 'cai', 'ca chua', 'bong cai'])) {
              score += 4;
            }
            if (_containsAny(normText, ['ba chi', 'mo', 'xuc xich'])) {
              score -= 2;
            }
          } else if (goal == 'an_chay') {
            if (_containsAny(normText, ['thit', 'bo', 'heo', 'ga', 'tom', 'ca'])) {
              score -= 5;
            }
            if (_containsAny(normText, ['rau', 'nam', 'dau', 'cu', 'ca'])) {
              score += 5;
            }
          } else if (goal == 'lau_tiec' &&
              _containsAny(normText, ['bo', 'tom', 'nam', 'rau', 'muc', 'thit'])) {
            score += 4;
          }
          final price = _parseNum(i['gia_cuoi'] ?? i['gia_goc']);
          return (item: i, score: score, price: price);
        }).toList()
          ..sort((a, b) {
            final cmp = b.score.compareTo(a.score);
            if (cmp != 0) return cmp;
            return a.price.compareTo(b.price);
          });

        if (budgetVnd != null && scoredIngs.isNotEmpty) {
          final targetCount = (servings != null && servings >= 4) ? 5 : 4;
          for (final candidate in scoredIngs) {
            if (matchedIngs.length >= targetCount) break;
            if (candidate.price <= 0) continue;
            if (estimatedTotal + candidate.price <= budgetVnd) {
              matchedIngs.add(candidate.item);
              estimatedTotal += candidate.price;
            }
          }
          if (matchedIngs.isEmpty) {
            final cheapest = List.of(scoredIngs)
              ..sort((a, b) => a.price.compareTo(b.price));
            for (final candidate in cheapest.take(3)) {
              matchedIngs.add(candidate.item);
              estimatedTotal += candidate.price;
            }
          }
        } else {
          final chosen = (scoredIngs.any((e) => e.score > 0)
                  ? scoredIngs.where((e) => e.score > 0)
                  : scoredIngs)
              .take(5)
              .toList();
          matchedIngs = chosen.map((e) => e.item).toList();
          for (final c in chosen) {
            estimatedTotal += c.price;
          }
        }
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
        final override = ingredientQtyOverrides[maNl];

        return NguyenLieuSuggestion(
          maNguyenLieu: maNl,
          tenNguyenLieu: (i['ten_nguyen_lieu'] ?? '').toString(),
          donVi: override?.unit ?? donVi,
          dinhLuong: override?.qty ?? '1',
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

      final goalLabel = switch (goal) {
        'giam_can' => 'Eat Clean / Giảm cân',
        'an_chay' => 'Thanh đạm / Ăn chay',
        'lau_tiec' => 'Lẩu & Tụ họp cuối tuần',
        'nhanh' => 'Nấu nhanh 15 phút',
        _ => null,
      };

      final ingNames = nguyenLieuSuggestions
          .map((n) {
            final qtyText = (n.dinhLuong != null && n.dinhLuong!.isNotEmpty && n.dinhLuong != '1')
                ? ' (${n.dinhLuong}${n.donVi ?? ''})'
                : '';
            return '• ${n.tenNguyenLieu}$qtyText — ${PriceFormatter.formatPrice(double.tryParse(n.gianHangSuggest?.gia ?? '0') ?? 0)}/${n.gianHangSuggest?.donViBan ?? n.donVi ?? 'Phần'}';
          })
          .join('\n');

      final replyText = StringBuffer();

      if (isSpecificDishQuery && matchedDishes.isNotEmpty) {
        final primaryDish = matchedDishes.first;
        final dishName = (primaryDish['ten_mon_an'] ?? '').toString();
        final minutes = (primaryDish['khoang_thoi_gian'] ?? '').toString();
        final dishServings =
            (servings ?? primaryDish['khau_phan_tieu_chuan'] ?? '').toString();
        final difficulty = (primaryDish['do_kho'] ?? '').toString();
        final prep = (primaryDish['so_che'] ?? '').toString().trim();
        final steps =
            (primaryDish['cach_thuc_hien'] ?? primaryDish['cach_lam'] ?? '')
                .toString()
                .trim();
        final servingNote = (primaryDish['cach_dung'] ?? '').toString().trim();

        replyText.writeln('🍲 **Gợi ý & Cách nấu $dishName:**');

        final meta = <String>[
          if (minutes.isNotEmpty && minutes != '0') '⏱️ Thời gian: $minutes phút',
          if (dishServings.isNotEmpty && dishServings != '0')
            '🍽️ Khẩu phần: $dishServings người',
          if (difficulty.isNotEmpty) '📊 Độ khó: $difficulty',
        ];
        if (meta.isNotEmpty) {
          replyText.writeln(meta.join(' • '));
        }
        if (prep.isNotEmpty) {
          replyText
            ..writeln()
            ..writeln('🔪 **Sơ chế:** $prep');
        }
        if (steps.isNotEmpty) {
          replyText
            ..writeln()
            ..writeln('👩‍🍳 **Các bước nấu:**')
            ..writeln(steps);
        }
        if (servingNote.isNotEmpty) {
          replyText
            ..writeln()
            ..writeln('💡 **Thưởng thức:** $servingNote');
        }
        if (monAnSuggestions.length > 1) {
          replyText
            ..writeln()
            ..writeln('✨ **Gợi ý món tương tự tại DNGO:**')
            ..writeln(
              monAnSuggestions.skip(1).map((d) => '• ${d.tenMonAn}').join('\n'),
            );
        }
      } else {
        replyText.writeln('Chào bạn! Mình đã lọc trực tiếp món ngon & nguyên liệu tươi tại chợ DNGO:');
        if (servings != null || budgetVnd != null || goalLabel != null) {
          final specs = <String>[
            if (goalLabel != null) 'Chế độ: $goalLabel',
            if (servings != null) 'Khẩu phần: $servings người',
            if (budgetVnd != null)
              'Ngân sách tối đa: ${PriceFormatter.formatPrice(budgetVnd.toDouble())}',
          ];
          replyText.writeln('🎯 ${specs.join(' • ')}');
        }
        if (monAnSuggestions.isNotEmpty) {
          final dishNames =
              monAnSuggestions.map((d) => '• ${d.tenMonAn}').join('\n');
          replyText
            ..writeln()
            ..writeln('🍲 **Gợi ý món ngon phù hợp:**')
            ..writeln(dishNames);
        }
      }

      if (nguyenLieuSuggestions.isNotEmpty) {
        replyText
          ..writeln()
          ..writeln('🥬 **Nguyên liệu đề xuất (bấm + để thêm vào giỏ):**')
          ..writeln(ingNames)
          ..writeln(
            '💰 Tổng dự kiến: **${PriceFormatter.formatPrice(estimatedTotal)}**${budgetVnd != null ? ' (vừa ngân sách)' : ''}',
          );
      }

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
            'Chào bạn! Hôm nay chợ đang có nhiều nguyên liệu tươi như thịt ba chỉ bò Úc, tôm sú sống, cá hồi và rau củ sạch. Bạn có thể hỏi "Thực đơn giảm cân 150k cho 2 người" để mình tính giỏ nguyên liệu ngay nhé!',
        conversationId: conversationId,
      );
    }
  }

  static double _parseNum(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? 0.0;
  }
}
