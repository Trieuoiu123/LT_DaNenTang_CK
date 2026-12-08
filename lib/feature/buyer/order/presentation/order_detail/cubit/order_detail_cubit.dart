import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../../core/config/app_config.dart';
import '../../../../../../core/utils/app_logger.dart';
import '../../../../../../core/services/order_service.dart';
import '../../../../../../core/services/nguyen_lieu_service.dart';
import '../../../../../../core/services/cart_api_service.dart';
import '../../../../../../core/dependency/injection.dart';
import '../../../../../../core/widgets/cart_badge_icon.dart';
import '../../../domain/usecases/order_usecases.dart';

part 'order_detail_state.dart';

/// Cubit quản lý logic cho OrderDetail
class OrderDetailCubit extends Cubit<OrderDetailState> {
  final OrderService _orderService;
  final ReorderUseCase? _reorderUseCase;
  final CartApiService? _cartApiService;

  OrderDetailCubit({
    OrderService? orderService,
    ReorderUseCase? reorderUseCase,
    CartApiService? cartApiService,
  })  : _orderService = orderService ?? getIt<OrderService>(),
        _reorderUseCase = reorderUseCase ??
            (isDependencyRegistered<ReorderUseCase>()
                ? getIt<ReorderUseCase>()
                : null),
        _cartApiService = cartApiService ??
            (isDependencyRegistered<CartApiService>()
                ? getIt<CartApiService>()
                : null),
        super(const OrderDetailInitial());

  /// Tải chi tiết đơn hàng từ API
  Future<void> loadOrderDetail(String orderId) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('Loading order detail for orderId: $orderId');
    }

    emit(const OrderDetailLoading());

    try {
      final response = await _orderService.getOrderDetail(orderId);
      var currentData = response.data;

      // Enrich images for items if missing
      try {
        final nguyenLieuService = getDependency<NguyenLieuService>();
        final enrichedItems = await Future.wait(currentData.items.map((item) async {
          if (item.nguyenLieu != null && (item.nguyenLieu!.hinhAnh == null || item.nguyenLieu!.hinhAnh!.isEmpty)) {
            try {
              final detail = await nguyenLieuService.getNguyenLieuDetail(item.maNguyenLieu);
              if (detail.data.hinhAnh != null && detail.data.hinhAnh!.isNotEmpty) {
                return item.copyWith(
                  nguyenLieu: item.nguyenLieu!.copyWith(hinhAnh: detail.data.hinhAnh),
                );
              }
            } catch (e) {
              AppLogger.warning('⚠️ [ORDER DETAIL] Could not fetch image for ${item.maNguyenLieu}: $e');
            }
          }
          return item;
        }));
        
        currentData = currentData.copyWith(items: enrichedItems);
      } catch (e) {
        AppLogger.error('❌ [ORDER DETAIL] Error enriching images: $e');
      }

      // Check if cubit is still open before continuing
      if (isClosed) return;

      if (AppConfig.enableApiLogging) {
        AppLogger.info('Order detail loaded successfully with enriched images');
      }

      emit(OrderDetailLoaded(orderDetail: currentData));
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('Failed to load order detail: $e');
      }

      if (!isClosed) {
        emit(OrderDetailFailure(
          errorMessage: 'Không thể tải chi tiết đơn hàng. Vui lòng thử lại.',
        ));
      }
    }
  }

  /// Hủy đơn hàng
  Future<void> cancelOrder(String orderId) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('Cancelling order: $orderId');
    }

    emit(const OrderDetailProcessing());

    try {
      final response = await _orderService.cancelOrder(orderId);

      if (isClosed) return;

      if (AppConfig.enableApiLogging) {
        AppLogger.info('Order cancelled successfully: ${response.message}');
      }

      emit(OrderDetailCancelled(
        message: response.message,
        orderId: orderId,
        restoredItemsCount: response.soMatHang,
      ));

      // Reload order detail to show updated status
      await loadOrderDetail(orderId);
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('Failed to cancel order: $e');
      }

      if (!isClosed) {
        emit(OrderDetailFailure(
          errorMessage: e.toString().replaceAll('Exception: ', ''),
        ));
      }
    }
  }

  /// Đặt lại đơn hàng (thêm lại các mặt hàng vào giỏ hàng thật)
  Future<void> reorder(String orderId) async {
    if (AppConfig.enableApiLogging) {
      AppLogger.info('Reordering: $orderId');
    }

    emit(const OrderDetailProcessing());

    try {
      if (_reorderUseCase != null) {
        await _reorderUseCase(orderId);
      } else {
        final detail = await _orderService.getOrderDetail(orderId);
        final cartApi = _cartApiService ?? getIt<CartApiService>();
        for (final item in detail.data.items) {
          await cartApi.addToCart(
            maNguyenLieu: item.maNguyenLieu,
            maGianHang: item.maGianHang,
            soLuong: (item.soLuong > 0 ? item.soLuong : 1).toDouble(),
          );
        }
      }

      if (isClosed) return;
      refreshCartBadge();

      emit(OrderDetailReordered(
        message: 'Đã thêm các sản phẩm của đơn hàng vào giỏ hàng',
        newOrderId: orderId,
      ));
    } catch (e) {
      if (AppConfig.enableApiLogging) {
        AppLogger.error('Failed to reorder: $e');
      }

      if (!isClosed) {
        emit(OrderDetailFailure(
          errorMessage: 'Không thể đặt lại đơn hàng. Vui lòng thử lại.',
        ));
      }
    }
  }
}
