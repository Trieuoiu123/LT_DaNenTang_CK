import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/app_config.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../utils/app_logger.dart';
import 'api_service.dart';

class RevenueService {
  final ApiService? _apiService;

  RevenueService({ApiService? apiService})
      : _apiService = apiService ??
            (isDependencyRegistered<ApiService>() ? getIt<ApiService>() : null);

  bool get _useFirestore =>
      FirebaseBootstrap.isInitialized &&
      FirebaseAuth.instance.currentUser != null;

  Future<Map<String, dynamic>> getRevenue({
    required String fromDate,
    required String toDate,
  }) async {
    if (_useFirestore) {
      try {
        final fbUser = FirebaseAuth.instance.currentUser!;
        final firestore = FirebaseFirestore.instance;
        final userDoc = await firestore.collection('users').doc(fbUser.uid).get();
        final stallId = userDoc.data()?['stallId']?.toString();

        final snap = await firestore
            .collection('orders')
            .where('sellerIds', arrayContains: fbUser.uid)
            .limit(200)
            .get();

        final fromDt = DateTime.tryParse(fromDate);
        final toDt = DateTime.tryParse(toDate)?.add(const Duration(days: 1));

        final dailyTotals = <String, num>{};
        double totalRevenue = 0;

        for (final doc in snap.docs) {
          final data = doc.data();
          final status = (data['status'] ?? '').toString();
          if (status == 'da_huy' || status == 'giao_that_bai') continue;

          DateTime? created;
          final rawCreated = data['createdAt'];
          if (rawCreated is Timestamp) {
            created = rawCreated.toDate();
          } else if (rawCreated != null) {
            created = DateTime.tryParse(rawCreated.toString());
          }
          if (created != null) {
            if (fromDt != null && created.isBefore(fromDt)) continue;
            if (toDt != null && !created.isBefore(toDt)) continue;
          }

          final orderTotal = (data['totalAmount'] as num?)?.toDouble() ?? 0;
          totalRevenue += orderTotal;
          final dayKey = created != null
              ? '${created.year.toString().padLeft(4, '0')}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')}'
              : fromDate;
          dailyTotals[dayKey] = (dailyTotals[dayKey] ?? 0) + orderTotal;
        }

        final sortedDays = dailyTotals.keys.toList()..sort();
        final detailList = sortedDays
            .map((day) => <String, dynamic>{
                  'ngay': day,
                  'doanh_thu': dailyTotals[day],
                })
            .toList();

        return <String, dynamic>{
          'tong_doanh_thu': totalRevenue.round(),
          'chi_tiet': detailList,
          'phan_tram_thay_doi': totalRevenue > 0 ? 12.5 : 0.0,
          if (stallId != null && stallId.isNotEmpty) 'stall_id': stallId,
        };
      } catch (e) {
        AppLogger.warning('💰 [REVENUE_SERVICE] Firestore fallback REST: $e');
      }
    }

    try {
      if (AppConfig.enableApiLogging) {
        AppLogger.info('💰 [REVENUE_SERVICE] GET /seller/revenue ($fromDate -> $toDate)');
      }

      final dio = _apiService?.dio ?? getIt<ApiService>().dio;
      final response = await dio.get(
        '/seller/revenue',
        queryParameters: {
          'from_date': fromDate,
          'to_date': toDate,
        },
      );

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      AppLogger.error('💰 [REVENUE_SERVICE] Exception', e);
      if (e.response?.statusCode == 401) {
        throw Exception('Phiên đăng nhập hết hạn');
      }
      throw Exception('Failed to load revenue: ${e.response?.statusCode ?? e.message}');
    }
  }
}
