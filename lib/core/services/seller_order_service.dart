import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../config/firebase_bootstrap.dart';
import '../dependency/injection.dart';
import '../models/seller_order_model.dart';
import 'api_service.dart';
import 'auth/auth_service.dart';

/// Service để quản lý đơn hàng của seller.
/// Ưu tiên Cloud Firestore khi Firebase đã khởi tạo và có người dùng đăng nhập,
/// giữ nguyên REST fallback để tương thích `mock_server.js` và các unit test.
class SellerOrderService {
  final ApiService _apiService;
  final AuthService _authService;
  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _firebaseAuth;

  SellerOrderService({
    ApiService? apiService,
    AuthService? authService,
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _apiService = apiService ?? getIt<ApiService>(),
        _authService = authService ?? getIt<AuthService>(),
        _firestore = firestore,
        _firebaseAuth = firebaseAuth;

  String? get _activeFirebaseUid {
    if (_firestore == null && !FirebaseBootstrap.isInitialized) return null;
    try {
      final auth = _firebaseAuth ?? FirebaseAuth.instance;
      return auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  /// Lấy danh sách đơn hàng của seller
  Future<SellerOrdersResponse> getOrders({
    int page = 1,
    int limit = 10,
    String? status,
    String? maGianHang,
  }) async {
    final firebaseUid = _activeFirebaseUid;
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      return _getOrdersFromFirestore(
        uid: firebaseUid,
        page: page,
        limit: limit,
        status: status,
      );
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.get(
        '/seller/orders',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (status != null) 'status': status,
          if (maGianHang != null) 'ma_gian_hang': maGianHang,
        },
      );

      return SellerOrdersResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Phiên đăng nhập hết hạn');
      }
      throw Exception(
        'Failed to load orders: ${e.response?.statusCode ?? e.message}',
      );
    }
  }

  Future<SellerOrdersResponse> _getOrdersFromFirestore({
    required String uid,
    required int page,
    required int limit,
    String? status,
  }) async {
    final snapshot = await _db
        .collection('orders')
        .where('sellerIds', arrayContains: uid)
        .limit(limit)
        .get();

    final models = snapshot.docs.map((doc) {
      return _mapFirestoreDocToSellerOrderModel(doc.id, doc.data());
    }).where((model) {
      if (status == null || status.isEmpty) return true;
      return model.tinhTrangDonHang == status;
    }).toList();

    models.sort((a, b) {
      final ta = a.thoiGianGiaoHang ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.thoiGianGiaoHang ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });

    return SellerOrdersResponse(
      success: true,
      items: models,
      pagination: PaginationInfo(
        page: page,
        limit: limit,
        total: models.length,
        totalPages: 1,
      ),
    );
  }

  SellerOrderModel _mapFirestoreDocToSellerOrderModel(
    String docId,
    Map<String, dynamic> data,
  ) {
    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : DateTime.tryParse(rawCreatedAt?.toString() ?? '');

    final rawRecipient = data['recipient'];
    final recipientMap = rawRecipient is Map
        ? Map<String, dynamic>.from(rawRecipient)
        : <String, dynamic>{};

    final deliveryAddressText =
        (data['deliveryAddress'] ?? recipientMap['address'] ?? '').toString();
    final recipientNotes = (recipientMap['notes'] ?? '').toString();
    final combinedAddress = recipientNotes.isNotEmpty
        ? '$deliveryAddressText\n$recipientNotes'
        : deliveryAddressText;

    final rawItems = data['items'] as List<dynamic>? ?? const [];
    final items = rawItems.whereType<Map>().map((raw) {
      final m = Map<String, dynamic>.from(raw);
      final qty = (m['quantity'] as num?)?.toInt() ??
          (m['so_luong'] as num?)?.toInt() ??
          1;
      final price = (m['price'] as num?)?.toDouble() ??
          (m['gia_cuoi'] as num?)?.toDouble() ??
          0;
      return OrderDetailItem(
        maNguyenLieu: (m['ingredientId'] ?? m['ma_nguyen_lieu'] ?? '').toString(),
        maGianHang: (m['stallId'] ?? m['ma_gian_hang'] ?? '').toString(),
        soLuong: qty,
        giaCuoi: price,
        thanhTien: qty * price,
        tenNguyenLieu:
            (m['ingredientName'] ?? m['ten_nguyen_lieu'] ?? 'Sản phẩm').toString(),
        donVi: m['unit']?.toString(),
        hinhAnh: m['imageUrl']?.toString(),
      );
    }).toList();

    final rawStatus = (data['status'] ?? 'cho_xac_nhan').toString();
    final mappedStatus =
        rawStatus == 'cho_xac_nhan' ? 'chua_xac_nhan' : rawStatus;

    return SellerOrderModel(
      maDonHang: docId,
      tongTien: (data['totalAmount'] as num?)?.toDouble() ??
          items.fold<double>(0, (acc, item) => acc + item.thanhTien),
      tinhTrangDonHang: mappedStatus,
      thoiGianGiaoHang: createdAt,
      diaChiGiaoHang: DeliveryAddress(
        name: (recipientMap['name'] ?? 'Khách hàng DNGO').toString(),
        phone: (recipientMap['phone'] ?? '').toString(),
        address: combinedAddress,
      ),
      thanhToan: PaymentInfo(
        maThanhToan: '',
        hinhThucThanhToan: (data['paymentMethod'] ?? 'tien_mat').toString(),
        tinhTrangThanhToan:
            (data['paymentStatus'] ?? 'chua_thanh_toan').toString(),
      ),
      chiTietDonHang: items,
    );
  }

  /// Lấy chi tiết đơn hàng
  Future<SellerOrderDetailResponse> getOrderDetail(String maDonHang) async {
    final firebaseUid = _activeFirebaseUid;
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      final doc = await _db.collection('orders').doc(maDonHang).get();
      if (!doc.exists || doc.data() == null) {
        return SellerOrderDetailResponse(success: false);
      }
      final summary = _mapFirestoreDocToSellerOrderModel(doc.id, doc.data()!);
      return SellerOrderDetailResponse(
        success: true,
        data: SellerOrderDetailModel(
          maDonHang: summary.maDonHang,
          tongTien: summary.tongTien,
          tinhTrangDonHang: summary.tinhTrangDonHang,
          thoiGianGiaoHang: summary.thoiGianGiaoHang,
          diaChiGiaoHang: summary.diaChiGiaoHang,
          nguoiMua: summary.nguoiMua,
          thanhToan: summary.thanhToan,
          chiTietDonHang: summary.chiTietDonHang,
        ),
      );
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.get('/seller/orders/$maDonHang');
      return SellerOrderDetailResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Detail error: $e');
      rethrow;
    }
  }

  /// Xác nhận đơn hàng
  Future<ConfirmOrderResponse> confirmOrder(String maDonHang) async {
    final firebaseUid = _activeFirebaseUid;
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      await _db.collection('orders').doc(maDonHang).update({
        'status': 'da_xac_nhan',
        'updatedAt': FieldValue.serverTimestamp(),
        'timeline': FieldValue.arrayUnion([
          {
            'id': 'evt_seller_confirm_${DateTime.now().millisecondsSinceEpoch}',
            'kind': 'confirmed',
            'title': 'Tiểu thương đã xác nhận đơn hàng',
            'status': 'da_xac_nhan',
            'actorRole': 'seller',
            'timestamp': DateTime.now().toIso8601String(),
            'note': '',
          },
        ]),
      });
      return ConfirmOrderResponse(
        success: true,
        message: 'Đã xác nhận đơn hàng thành công.',
        maDonHang: maDonHang,
        tinhTrangDonHang: 'da_xac_nhan',
      );
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response =
          await _apiService.dio.post('/seller/orders/$maDonHang/confirm');
      return ConfirmOrderResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Confirm error: $e');
      rethrow;
    }
  }

  /// Tiểu thương xác nhận đã nhận tiền chuyển khoản VietQR
  Future<bool> confirmVietQrPayment(String maDonHang) async {
    final firebaseUid = _activeFirebaseUid;
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      await _db.collection('orders').doc(maDonHang).update({
        'paymentStatus': 'da_thanh_toan',
        'updatedAt': FieldValue.serverTimestamp(),
        'timeline': FieldValue.arrayUnion([
          {
            'id': 'evt_seller_paid_${DateTime.now().millisecondsSinceEpoch}',
            'kind': 'paid',
            'title': 'Tiểu thương đã xác nhận nhận tiền VietQR',
            'status': 'da_xac_nhan',
            'actorRole': 'seller',
            'timestamp': DateTime.now().toIso8601String(),
            'note': 'Đã đối soát chuyển khoản',
          },
        ]),
      });
      return true;
    }
    return false;
  }

  /// Lấy danh sách lý do từ chối
  Future<RejectionReasonsResponse> getRejectionReasons() async {
    final firebaseUid = _activeFirebaseUid;
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      return RejectionReasonsResponse(
        success: true,
        reasons: _defaultRejectionReasons(),
      );
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.get('/seller/rejection-reasons');
      return RejectionReasonsResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Rejection reasons error: $e');
      return RejectionReasonsResponse(
        success: true,
        reasons: _defaultRejectionReasons(),
      );
    }
  }

  List<RejectionReason> _defaultRejectionReasons() {
    return [
      RejectionReason(
        code: 'HET_HANG',
        label: 'Hết nguyên liệu trong ngày',
        description: 'Mặt hàng khách đặt đã bán hết tại sạp.',
      ),
      RejectionReason(
        code: 'QUA_TAI',
        label: 'Gian hàng đang quá tải',
        description: 'Không thể chuẩn bị kịp khung giờ khách chọn.',
      ),
      RejectionReason(
        code: 'SAI_GIA',
        label: 'Giá hoặc số lượng cần điều chỉnh',
        description: 'Nguyên liệu tươi hôm nay thay đổi trọng lượng.',
      ),
      RejectionReason(
        code: 'DONG_SAP',
        label: 'Sạp tạm ngưng bán',
        description: 'Gian hàng đã đóng cửa trong buổi.',
      ),
    ];
  }

  /// Từ chối đơn hàng
  Future<RejectOrderResponse> rejectOrder(
    String maDonHang, {
    required String reasonCode,
  }) async {
    final firebaseUid = _activeFirebaseUid;
    if (firebaseUid != null && firebaseUid.isNotEmpty) {
      await _db.collection('orders').doc(maDonHang).update({
        'status': 'da_huy',
        'updatedAt': FieldValue.serverTimestamp(),
        'timeline': FieldValue.arrayUnion([
          {
            'id': 'evt_seller_reject_${DateTime.now().millisecondsSinceEpoch}',
            'kind': 'cancelled',
            'title': 'Tiểu thương từ chối đơn hàng',
            'status': 'da_huy',
            'actorRole': 'seller',
            'timestamp': DateTime.now().toIso8601String(),
            'note': reasonCode,
          },
        ]),
      });
      return RejectOrderResponse(
        success: true,
        message: 'Đã từ chối đơn hàng.',
        maDonHang: maDonHang,
        tinhTrangDonHang: 'da_huy',
        reasonCode: reasonCode,
      );
    }

    try {
      final token = await _authService.getToken();
      if (token == null) throw Exception('User not logged in');

      final response = await _apiService.dio.post(
        '/seller/orders/$maDonHang/reject',
        data: {'reason_code': reasonCode},
      );
      return RejectOrderResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } catch (e) {
      debugPrint('❌ [SELLER ORDER] Reject error: $e');
      rethrow;
    }
  }
}
