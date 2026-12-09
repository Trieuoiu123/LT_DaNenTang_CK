import '../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../core/offline/connectivity_service.dart';
import '../../../../../core/offline/local_database_service.dart';
import '../../../../../core/offline/sync_manager.dart';
import '../../../../../core/services/order_service.dart';
import '../../../cart/domain/repositories/cart_repository.dart';
import '../../domain/entities/order_entity.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/firebase_order_datasource.dart';
import '../models/order_model.dart';

class OrderRepositoryImpl implements OrderRepository {
  final FirebaseOrderDataSource? _firebaseDataSource;
  final OrderService _restOrderService;
  final CartRepository _cartRepository;
  final LocalDatabaseService _localDb;
  final ConnectivityService _connectivityService;
  final SyncManager? _syncManager;
  final bool Function()? _isFirebaseReady;

  OrderRepositoryImpl({
    FirebaseOrderDataSource? firebaseDataSource,
    required OrderService restOrderService,
    required CartRepository cartRepository,
    required LocalDatabaseService localDb,
    required ConnectivityService connectivityService,
    SyncManager? syncManager,
    bool Function()? isFirebaseReady,
  })  : _firebaseDataSource = firebaseDataSource,
        _restOrderService = restOrderService,
        _cartRepository = cartRepository,
        _localDb = localDb,
        _connectivityService = connectivityService,
        _syncManager = syncManager,
        _isFirebaseReady = isFirebaseReady;

  bool get _useFirebase =>
      (_isFirebaseReady?.call() ?? FirebaseBootstrap.isInitialized) &&
      _firebaseDataSource != null;

  @override
  Future<List<OrderSummaryEntity>> getOrders({
    int page = 1,
    int limit = 20,
  }) async {
    final online = await _connectivityService.isOnline;
    if (!online) {
      return _readCachedOrders();
    }

    try {
      final List<OrderSummaryModel> items;
      if (_useFirebase) {
        items = await _firebaseDataSource!.getOrders(limit: limit);
      } else {
        final response = await _restOrderService.getOrders(
          page: page,
          limit: limit,
        );
        items = response.items
            .map((o) => OrderSummaryModel(
                  orderId: o.maDonHang,
                  shopName: o.diaChiGiaoHang?.name ?? 'Đơn hàng',
                  totalAmount: o.tongTien,
                  status: o.tinhTrangDonHang,
                  orderDate: o.thoiGianGiaoHang ?? DateTime.now(),
                  paymentStatus: o.thanhToan?.tinhTrangThanhToan,
                  paymentMethod: o.thanhToan?.hinhThucThanhToan,
                ))
            .toList();
      }
      await _localDb.putCache(
        key: 'buyer_orders_list',
        collection: 'orders',
        payload: {'items': items.map((e) => e.toJson()).toList()},
      );
      return items;
    } catch (_) {
      final cached = await _readCachedOrders();
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<List<OrderSummaryModel>> _readCachedOrders() async {
    final data = await _localDb.getCache('buyer_orders_list');
    final items = data?['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => OrderSummaryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<OrderDetailEntity> getOrderDetail(String orderId) async {
    final online = await _connectivityService.isOnline;
    if (!online) {
      final cached = await _readCachedOrderDetail(orderId);
      if (cached != null) return cached;
      throw Exception('Không có kết nối mạng và chưa có bản sao lưu đơn hàng.');
    }

    try {
      final OrderDetailEntity detail;
      if (_useFirebase) {
        detail = await _firebaseDataSource!.getOrderDetail(orderId);
      } else {
        final res = await _restOrderService.getOrderDetail(orderId);
        final d = res.data;
        detail = OrderDetailEntity(
          orderId: d.maDonHang,
          status: d.tinhTrangDonHang,
          totalAmount: d.tongTien,
          items: d.items
              .map((item) => OrderItemEntity(
                    ingredientId: item.maNguyenLieu,
                    stallId: item.maGianHang,
                    name: item.nguyenLieu?.tenNguyenLieu ?? item.maNguyenLieu,
                    quantity: item.soLuong.toDouble(),
                    price: item.giaCuoi,
                    unit: item.nguyenLieu?.donVi,
                    imageUrl: item.nguyenLieu?.hinhAnh,
                  ))
              .toList(),
          timeline: OrderTimelineBuilder.normalize(
            d.timeline,
            currentStatus: d.tinhTrangDonHang,
            createdAt: d.thoiGianGiaoHang,
          ),
          shipperName: d.shipperName,
          shipperPhone: d.shipperPhone,
          deliveryAddress: d.diaChiGiaoHang?.address,
          paymentMethod: d.thanhToan?.hinhThucThanhToan,
          paymentStatus: d.thanhToan?.tinhTrangThanhToan,
          codCollected: d.codCollected,
          createdAt: d.thoiGianGiaoHang,
        );
      }
      await _cacheOrderDetail(detail);
      return detail;
    } catch (_) {
      final cached = await _readCachedOrderDetail(orderId);
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<void> _cacheOrderDetail(OrderDetailEntity detail) async {
    await _localDb.putCache(
      key: 'order_detail_${detail.orderId}',
      collection: 'order_details',
      payload: {
        'orderId': detail.orderId,
        'status': detail.status,
        'totalAmount': detail.totalAmount,
        'shipperId': detail.shipperId,
        'shipperName': detail.shipperName,
        'shipperPhone': detail.shipperPhone,
        'deliveryAddress': detail.deliveryAddress,
        'paymentMethod': detail.paymentMethod,
        'paymentStatus': detail.paymentStatus,
        'codAmount': detail.codAmount,
        'codCollected': detail.codCollected,
        'createdAt': detail.createdAt?.toIso8601String(),
        'timeline': detail.timeline.map((e) => e.toMap()).toList(),
        'items': detail.items
            .map((item) => {
                  'ingredientId': item.ingredientId,
                  'stallId': item.stallId,
                  'name': item.name,
                  'quantity': item.quantity,
                  'price': item.price,
                  'unit': item.unit,
                  'imageUrl': item.imageUrl,
                })
            .toList(),
      },
    );
  }

  Future<OrderDetailEntity?> _readCachedOrderDetail(String orderId) async {
    final raw = await _localDb.getCache('order_detail_$orderId');
    if (raw == null) return null;
    final rawItems = raw['items'] as List<dynamic>? ?? const [];
    final items = rawItems.whereType<Map>().map((m) {
      final map = Map<String, dynamic>.from(m);
      return OrderItemEntity(
        ingredientId: (map['ingredientId'] ?? '').toString(),
        stallId: (map['stallId'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
        quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
        price: (map['price'] as num?)?.toDouble() ?? 0,
        unit: map['unit']?.toString(),
        imageUrl: map['imageUrl']?.toString(),
      );
    }).toList();
    final status = (raw['status'] ?? 'cho_xac_nhan').toString();
    final createdAt = DateTime.tryParse(raw['createdAt']?.toString() ?? '');
    final rawTimeline = raw['timeline'] as List<dynamic>? ?? const [];
    final parsedTimeline = rawTimeline
        .whereType<Map>()
        .map((e) => OrderTimelineEventEntity.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    return OrderDetailEntity(
      orderId: (raw['orderId'] ?? orderId).toString(),
      status: status,
      totalAmount: (raw['totalAmount'] as num?)?.toDouble() ?? 0,
      items: items,
      timeline: OrderTimelineBuilder.normalize(
        parsedTimeline,
        currentStatus: status,
        createdAt: createdAt,
      ),
      shipperId: raw['shipperId']?.toString(),
      shipperName: raw['shipperName']?.toString(),
      shipperPhone: raw['shipperPhone']?.toString(),
      deliveryAddress: raw['deliveryAddress']?.toString(),
      paymentMethod: raw['paymentMethod']?.toString(),
      paymentStatus: raw['paymentStatus']?.toString(),
      codAmount: (raw['codAmount'] as num?)?.toDouble() ?? 0,
      codCollected: raw['codCollected'] == true,
      createdAt: createdAt,
    );
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    final online = await _connectivityService.isOnline;
    if (!online) {
      final cachedDetail = await _readCachedOrderDetail(orderId);
      if (cachedDetail != null) {
        await _cacheOrderDetail(
          OrderDetailEntity(
            orderId: cachedDetail.orderId,
            status: 'da_huy',
            totalAmount: cachedDetail.totalAmount,
            items: cachedDetail.items,
          ),
        );
      }
      await _localDb.enqueueSyncOperation(
        entityType: 'order_cancel',
        entityId: orderId,
        operation: 'cancel',
        payload: {'orderId': orderId},
      );
      await _syncManager?.refreshPendingCount(isOnlineOverride: false);
      return;
    }

    if (_useFirebase) {
      await _firebaseDataSource!.cancelOrder(orderId);
    } else {
      await _restOrderService.cancelOrder(orderId);
    }

    final cachedDetail = await _readCachedOrderDetail(orderId);
    if (cachedDetail != null) {
      await _cacheOrderDetail(
        OrderDetailEntity(
          orderId: cachedDetail.orderId,
          status: 'da_huy',
          totalAmount: cachedDetail.totalAmount,
          items: cachedDetail.items,
        ),
      );
    }
  }

  @override
  Future<String> reorder(String orderId) async {
    final detail = await getOrderDetail(orderId);
    for (final item in detail.items) {
      await _cartRepository.addToCart(
        ingredientId: item.ingredientId,
        stallId: item.stallId,
        quantity: item.quantity > 0 ? item.quantity : 1,
        ingredientName: item.name,
        imageUrl: item.imageUrl ?? '',
        price: item.price,
      );
    }
    return detail.orderId;
  }
}
