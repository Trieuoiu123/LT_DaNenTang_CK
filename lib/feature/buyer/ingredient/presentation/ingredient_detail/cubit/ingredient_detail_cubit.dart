import 'package:flutter_bloc/flutter_bloc.dart';
import 'ingredient_detail_state.dart';
import '../../../../../../core/dependency/injection.dart';
import '../../../../../../core/models/nguyen_lieu_model.dart';
import '../../../../../../core/services/cart_api_service.dart';
import '../../../../../../core/services/nguyen_lieu_service.dart';
import '../../../../../../core/services/review_api_service.dart';
import '../../../../../../core/utils/app_logger.dart';
import '../../../../../../core/utils/price_formatter.dart';
import '../../../domain/usecases/get_ingredient_detail_usecase.dart';
import '../../../../cart/domain/usecases/cart_usecases.dart';

/// Cubit quản lý state cho IngredientDetail (tách biệt hoàn toàn khỏi Flutter UI/BuildContext).
class IngredientDetailCubit extends Cubit<IngredientDetailState> {
  final NguyenLieuService? _nguyenLieuService;
  final ReviewApiService _reviewService;
  final CartApiService _cartApiService;
  final GetIngredientDetailUseCase? _getDetailUseCase;
  final AddToCartUseCase? _addToCartUseCase;

  IngredientDetailCubit({
    NguyenLieuService? nguyenLieuService,
    ReviewApiService? reviewService,
    CartApiService? cartApiService,
    GetIngredientDetailUseCase? getDetailUseCase,
    AddToCartUseCase? addToCartUseCase,
  })  : _nguyenLieuService = nguyenLieuService ??
            (isDependencyRegistered<NguyenLieuService>()
                ? getIt<NguyenLieuService>()
                : null),
        _reviewService = reviewService ??
            (isDependencyRegistered<ReviewApiService>()
                ? getIt<ReviewApiService>()
                : ReviewApiService()),
        _cartApiService = cartApiService ??
            (isDependencyRegistered<CartApiService>()
                ? getIt<CartApiService>()
                : CartApiService()),
        _getDetailUseCase = getDetailUseCase ??
            (isDependencyRegistered<GetIngredientDetailUseCase>()
                ? getIt<GetIngredientDetailUseCase>()
                : null),
        _addToCartUseCase = addToCartUseCase ??
            (isDependencyRegistered<AddToCartUseCase>()
                ? getIt<AddToCartUseCase>()
                : null),
        super(const IngredientDetailState());

  /// Load thông tin chi tiết nguyên liệu từ Firebase/API/Cache
  Future<void> loadIngredientDetails({
    String? maNguyenLieu,
    String? ingredientName,
    String? ingredientImage,
    String? price,
    String? unit,
    String? shopName,
  }) async {
    emit(state.copyWith(isLoading: true));

    if (maNguyenLieu == null || maNguyenLieu.isEmpty) {
      emit(state.copyWith(
        ingredientName: ingredientName ?? '',
        ingredientImage: ingredientImage ?? '',
        price: price ?? '',
        unit: unit ?? 'Ký',
        shopName: shopName ?? '',
        isLoading: false,
        errorMessage: 'Không tìm thấy mã nguyên liệu để tải dữ liệu.',
      ));
      return;
    }

    try {
      if (_getDetailUseCase != null) {
        try {
          final entity = await _getDetailUseCase(maNguyenLieu);
          final sellers = entity.sellers
              .map((s) => Seller(
                    maGianHang: s.stallId,
                    tenGianHang: s.stallName,
                    viTri: s.position,
                    price: PriceFormatter.formatPrice(s.finalPrice),
                    originalPrice: s.originalPrice > 0
                        ? PriceFormatter.formatPrice(s.originalPrice)
                        : null,
                    hasDiscount: s.originalPrice > s.finalPrice,
                    imagePath: s.imageUrl,
                    soLuongBan: s.stockQuantity,
                    unit: s.unit,
                    tinhTrang: s.status,
                  ))
              .toList();

          final totalStock = sellers
              .where((s) => s.conHang)
              .fold<int>(0, (acc, seller) => acc + seller.soLuongBan);
          final firstSeller = sellers.isNotEmpty ? sellers.first : null;
          emit(state.copyWith(
            maNguyenLieu: entity.id,
            ingredientName: entity.name,
            ingredientImage: entity.imageUrl ?? '',
            price: firstSeller?.price ??
                PriceFormatter.formatPrice(
                    entity.finalPrice ?? entity.originalPrice ?? 0),
            unit: firstSeller?.unit ?? entity.unit ?? 'Ký',
            shopName: entity.categoryName,
            soldCount: totalStock,
            sellers: sellers,
            selectedSeller: firstSeller,
            description: 'Có ${entity.stallCount} gian hàng đang bán sản phẩm này',
            relatedProducts: const [],
            recommendedProducts: const [],
            isLoading: false,
          ));
          if (firstSeller != null) {
            loadReviewsForSeller(firstSeller.maGianHang);
          }
          _loadRandomProducts(entity.id);
          return;
        } catch (e) {
          AppLogger.warning('⚠️ UseCase getIngredientDetail fallback REST: $e');
        }
      }

      if (_nguyenLieuService != null) {
        final response = await _nguyenLieuService.getNguyenLieuDetail(maNguyenLieu);
        final detail = response.data;

        final sellers = response.sellers.data.map((seller) {
          return Seller(
            maGianHang: seller.maGianHang,
            tenGianHang: seller.tenGianHang,
            viTri: seller.viTri,
            price: _formatPrice(seller.giaCuoi, seller.giaGoc),
            originalPrice: _formatOriginalPrice(seller.giaGoc, seller.giaCuoi),
            hasDiscount: _hasDiscount(seller.giaGoc, seller.giaCuoi),
            imagePath: seller.hinhAnh,
            soLuongBan: seller.soLuongBan,
            unit: seller.donViBan,
            tinhTrang: seller.tinhTrang,
          );
        }).toList();

        final totalStock = sellers
            .where((s) => s.conHang)
            .fold<int>(0, (acc, seller) => acc + seller.soLuongBan);

        final displayPrice = sellers.isNotEmpty
            ? sellers.first.price
            : _formatPrice(detail.giaCuoi, detail.giaGoc);
        final displayUnit = sellers.isNotEmpty && sellers.first.unit != null
            ? sellers.first.unit!
            : (detail.donVi ?? 'Ký');

        final firstSeller = sellers.isNotEmpty ? sellers.first : null;

        emit(state.copyWith(
          maNguyenLieu: detail.maNguyenLieu,
          ingredientName: detail.tenNguyenLieu,
          ingredientImage: detail.hinhAnh ?? '',
          price: displayPrice,
          unit: displayUnit,
          shopName: detail.tenNhomNguyenLieu,
          soldCount: totalStock,
          sellers: sellers,
          selectedSeller: firstSeller,
          description: 'Có ${detail.soGianHang} gian hàng đang bán sản phẩm này',
          relatedProducts: const [],
          recommendedProducts: const [],
          isLoading: false,
        ));

        if (firstSeller != null) {
          loadReviewsForSeller(firstSeller.maGianHang);
        }
        _loadRandomProducts(detail.maNguyenLieu);
      } else {
        throw Exception('Chưa cấu hình NguyenLieuService hoặc UseCase');
      }
    } catch (e) {
      AppLogger.warning('⚠️ Lỗi khi fetch chi tiết nguyên liệu: $e');
      emit(state.copyWith(
        ingredientName: ingredientName ?? '',
        ingredientImage: ingredientImage ?? '',
        price: price ?? '',
        unit: unit ?? 'Ký',
        shopName: shopName ?? '',
        isLoading: false,
        errorMessage: 'Không thể tải thông tin nguyên liệu: $e',
      ));
    }
  }

  String _formatPrice(String? giaCuoi, double? giaGoc) {
    if (giaCuoi != null && giaCuoi.isNotEmpty && giaCuoi != 'null') {
      final parsed = PriceFormatter.parsePrice(giaCuoi);
      if (parsed != null && parsed > 0) {
        return PriceFormatter.formatPrice(parsed);
      }
    }
    if (giaGoc != null && giaGoc > 0) {
      return PriceFormatter.formatPrice(giaGoc);
    }
    return '0đ';
  }

  String? _formatOriginalPrice(double? giaGoc, String? giaCuoi) {
    if (giaGoc == null || giaGoc <= 0) return null;
    if (giaCuoi == null || giaCuoi.isEmpty || giaCuoi == 'null') return null;
    return PriceFormatter.formatPrice(giaGoc);
  }

  bool _hasDiscount(double? giaGoc, String? giaCuoi) {
    if (giaGoc == null || giaGoc <= 0) return false;
    if (giaCuoi == null || giaCuoi.isEmpty || giaCuoi == 'null') return false;
    return true;
  }

  void toggleFavorite() {
    emit(state.copyWith(isFavorite: !state.isFavorite));
  }

  Future<void> addToCart({
    String? overrideIngredientId,
    String? overrideIngredientName,
    String? overrideStallId,
    String? overrideStallName,
    String? overrideImage,
    double? overridePrice,
    double? overrideQuantity,
  }) async {
    final targetId = overrideIngredientId ?? state.maNguyenLieu;
    final seller = state.selectedSeller;
    final targetStallId = overrideStallId ?? seller?.maGianHang ?? '';

    if (targetId == null || targetId.isEmpty) return;

    if (overrideStallId == null && seller != null && !seller.isMoCua) {
      emit(state.copyWith(
        lastCartActionSuccess: false,
        lastCartActionMessage:
            'Gian hàng đang đóng cửa, không thể thêm vào giỏ hàng',
      ));
      return;
    }

    emit(state.copyWith(isAddingToCart: true));

    try {
      final qty = overrideQuantity ?? state.quantity.toDouble();
      if (_addToCartUseCase != null) {
        await _addToCartUseCase(AddToCartParams(
          ingredientId: targetId,
          stallId: targetStallId,
          quantity: qty,
          stallName: overrideStallName ?? seller?.tenGianHang ?? '',
          ingredientName: overrideIngredientName ?? state.ingredientName,
          imageUrl: overrideImage ?? state.ingredientImage,
          price: overridePrice ??
              PriceFormatter.parsePrice(seller?.price ?? state.price) ??
              0,
        ));
      } else {
        final response = await _cartApiService.addToCart(
          maNguyenLieu: targetId,
          maGianHang: targetStallId,
          soLuong: qty,
        );
        if (!response.success) {
          throw Exception(response.message ?? 'Không thể thêm vào giỏ hàng');
        }
      }

      emit(state.copyWith(
        isAddingToCart: false,
        cartItemCount: state.cartItemCount + qty.round(),
        cartBadgeDirty: true,
        lastCartActionSuccess: true,
        lastCartActionMessage: 'Đã thêm vào giỏ hàng thành công',
      ));
    } catch (e) {
      var errorMsg = e.toString();
      if (errorMsg.contains('Gian hàng đang đóng cửa')) {
        errorMsg = 'Gian hàng đang đóng cửa, không thể thêm vào giỏ hàng';
      }
      emit(state.copyWith(
        isAddingToCart: false,
        lastCartActionSuccess: false,
        lastCartActionMessage: errorMsg,
      ));
    }
  }

  void clearCartActionMessage() {
    emit(state.copyWith(
      lastCartActionMessage: null,
      lastCartActionSuccess: null,
      cartBadgeDirty: false,
    ));
  }

  void updateCartItemCount(int count) {
    emit(state.copyWith(cartItemCount: count));
  }

  /// Chuẩn bị dữ liệu Mua ngay để tầng Screen điều hướng (giữ Cubit thuần logic).
  Map<String, dynamic>? buildBuyNowArguments() {
    if (state.maNguyenLieu == null || state.maNguyenLieu!.isEmpty) {
      return null;
    }
    if (state.selectedSeller == null) {
      return null;
    }
    return {
      'isBuyNow': true,
      'maNguyenLieu': state.maNguyenLieu,
      'tenNguyenLieu': state.ingredientName,
      'maGianHang': state.selectedSeller!.maGianHang,
      'tenGianHang': state.selectedSeller!.tenGianHang,
      'hinhAnh': state.ingredientImage,
      'gia': state.price,
      'donVi': state.unit,
      'soLuong': state.quantity,
    };
  }

  void selectSeller(Seller seller) {
    emit(state.copyWith(
      selectedSeller: seller,
      price: seller.price,
      unit: seller.unit ?? state.unit,
      shopName: seller.tenGianHang,
      reviews: const [],
      totalReviews: 0,
      avgRating: 0.0,
    ));
    loadReviewsForSeller(seller.maGianHang);
  }

  Future<void> loadReviewsForSeller(String maGianHang) async {
    emit(state.copyWith(isLoadingReviews: true));

    try {
      final response = await _reviewService.getStoreReviews(maGianHang);
      if (response.success) {
        emit(state.copyWith(
          reviews: response.items,
          totalReviews: response.total,
          avgRating: response.avg,
          isLoadingReviews: false,
        ));
      } else {
        emit(state.copyWith(
          reviews: const [],
          totalReviews: 0,
          avgRating: 0.0,
          isLoadingReviews: false,
        ));
      }
    } catch (e) {
      AppLogger.error('❌ [REVIEWS] Error loading reviews: $e');
      emit(state.copyWith(
        reviews: const [],
        totalReviews: 0,
        avgRating: 0.0,
        isLoadingReviews: false,
      ));
    }
  }

  void increaseQuantity() {
    final maxQuantity = state.selectedSeller?.soLuongBan ?? 999;
    if (state.quantity < maxQuantity) {
      emit(state.copyWith(quantity: state.quantity + 1));
    } else {
      emit(state.copyWith(errorMessage: 'Chỉ còn $maxQuantity sản phẩm'));
    }
  }

  void decreaseQuantity() {
    if (state.quantity > 1) {
      emit(state.copyWith(quantity: state.quantity - 1));
    }
  }

  Future<void> _loadRandomProducts(String currentMaNguyenLieu) async {
    if (_nguyenLieuService == null) return;

    try {
      final response = await _nguyenLieuService.getNguyenLieuList(
        page: 1,
        limit: 20,
        sort: 'ten_nguyen_lieu',
        order: 'asc',
        hinhAnh: true,
      );
      if (isClosed) return;

      final filteredProducts = response.data
          .where((p) => p.maNguyenLieu != currentMaNguyenLieu)
          .toList()
        ..shuffle();

      final relatedList = filteredProducts.take(6).toList();
      final recommendedList = filteredProducts.skip(6).take(6).toList();

      final relatedProducts = relatedList
          .map((p) => RelatedProduct(
                maNguyenLieu: p.maNguyenLieu,
                name: p.tenNguyenLieu,
                price: _formatPriceFromModel(p),
                imagePath: p.hinhAnh ?? '',
                shopName: p.tenNhomNguyenLieu,
                soldCount: p.soGianHang,
                unit: p.donVi,
              ))
          .toList();

      final recommendedProducts = recommendedList
          .map((p) => RelatedProduct(
                maNguyenLieu: p.maNguyenLieu,
                name: p.tenNguyenLieu,
                price: _formatPriceFromModel(p),
                imagePath: p.hinhAnh ?? '',
                shopName: p.tenNhomNguyenLieu,
                soldCount: p.soGianHang,
                unit: p.donVi,
              ))
          .toList();

      emit(state.copyWith(
        relatedProducts: relatedProducts,
        recommendedProducts: recommendedProducts,
      ));
    } catch (e) {
      AppLogger.error('❌ [RANDOM] Error loading random products: $e');
    }
  }

  String _formatPriceFromModel(NguyenLieuModel product) {
    if (product.giaCuoi != null) {
      final parsed = PriceFormatter.parsePrice(product.giaCuoi!);
      if (parsed != null && parsed > 0) {
        return PriceFormatter.formatPrice(parsed);
      }
    }
    if (product.giaGoc != null && product.giaGoc! > 0) {
      return PriceFormatter.formatPrice(product.giaGoc!);
    }
    return '0đ';
  }
}
