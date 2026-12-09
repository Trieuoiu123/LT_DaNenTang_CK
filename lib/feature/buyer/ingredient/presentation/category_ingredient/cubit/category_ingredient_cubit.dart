import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'category_ingredient_state.dart';
import '../../../../../../core/dependency/injection.dart';
import '../../../../../../core/services/nguyen_lieu_service.dart';
import '../../../../../../core/utils/price_formatter.dart';
import '../../../domain/entities/ingredient_entity.dart';
import '../../../domain/usecases/get_ingredients_usecase.dart';

/// Cubit quản lý state cho Category Ingredient Screen (ưu tiên đi qua Domain UseCase).
class CategoryIngredientCubit extends Cubit<CategoryIngredientState> {
  final GetIngredientsUseCase? _getIngredientsUseCase;
  final NguyenLieuService? _nguyenLieuService;

  CategoryIngredientCubit({
    GetIngredientsUseCase? getIngredientsUseCase,
    NguyenLieuService? nguyenLieuService,
  })  : _getIngredientsUseCase = getIngredientsUseCase ??
            (isDependencyRegistered<GetIngredientsUseCase>()
                ? getIt<GetIngredientsUseCase>()
                : null),
        _nguyenLieuService = nguyenLieuService ??
            (isDependencyRegistered<NguyenLieuService>()
                ? getIt<NguyenLieuService>()
                : null),
        super(const CategoryIngredientInitial());

  /// Load nguyên liệu theo danh mục
  Future<void> loadIngredientsByCategory(
    String categoryId,
    String categoryName,
  ) async {
    emit(const CategoryIngredientLoading());

    try {
      debugPrint(
        '🔍 [CategoryIngredientCubit] Loading ingredients for category: $categoryName ($categoryId)',
      );

      final List<CategoryIngredientItem> ingredients;
      final bool hasMore;

      if (_getIngredientsUseCase != null) {
        final entities = await _getIngredientsUseCase(
          GetIngredientsParams(
            page: 1,
            limit: 20,
            categoryId: categoryId,
          ),
        );
        if (isClosed) return;
        ingredients = entities.map(_mapEntity).toList();
        hasMore = entities.length >= 20;
      } else if (_nguyenLieuService != null) {
        final response = await _nguyenLieuService.getNguyenLieuList(
          page: 1,
          limit: 20,
          sort: 'ten_nguyen_lieu',
          order: 'asc',
          hinhAnh: true,
          maNhomNguyenLieu: categoryId,
        );
        if (isClosed) return;
        ingredients = response.data.map((item) {
          return CategoryIngredientItem(
            maNguyenLieu: item.maNguyenLieu,
            tenNguyenLieu: item.tenNguyenLieu,
            hinhAnh: item.hinhAnh,
            price: _formatPrice(item.giaCuoi, item.giaGoc),
            originalPrice: _formatOriginalPrice(item.giaGoc, item.giaCuoi),
            hasDiscount: _hasDiscount(item.giaGoc, item.giaCuoi),
            tenNhomNguyenLieu: item.tenNhomNguyenLieu,
            soGianHang: item.soGianHang,
          );
        }).toList();
        hasMore = response.meta.hasNext;
      } else {
        throw Exception('Ingredient data source not available');
      }

      debugPrint(
        '✅ [CategoryIngredientCubit] Found ${ingredients.length} ingredients in category',
      );

      emit(CategoryIngredientLoaded(
        categoryId: categoryId,
        categoryName: categoryName,
        ingredients: ingredients,
        currentPage: 1,
        hasMore: hasMore,
        isLoadingMore: false,
      ));
    } catch (e) {
      debugPrint('❌ [CategoryIngredientCubit] Error: $e');
      if (!isClosed) {
        emit(CategoryIngredientError('Lỗi khi tải nguyên liệu: $e'));
      }
    }
  }

  /// Load more ingredients
  Future<void> loadMore() async {
    if (state is! CategoryIngredientLoaded) return;

    final currentState = state as CategoryIngredientLoaded;
    if (currentState.isLoadingMore || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    try {
      final nextPage = currentState.currentPage + 1;
      final List<CategoryIngredientItem> newIngredients;
      final bool hasMore;

      if (_getIngredientsUseCase != null) {
        final entities = await _getIngredientsUseCase(
          GetIngredientsParams(
            page: nextPage,
            limit: 20,
            categoryId: currentState.categoryId,
          ),
        );
        if (isClosed) return;
        newIngredients = entities.map(_mapEntity).toList();
        hasMore = entities.length >= 20;
      } else if (_nguyenLieuService != null) {
        final response = await _nguyenLieuService.getNguyenLieuList(
          page: nextPage,
          limit: 20,
          sort: 'ten_nguyen_lieu',
          order: 'asc',
          hinhAnh: true,
          maNhomNguyenLieu: currentState.categoryId,
        );
        if (isClosed) return;
        newIngredients = response.data.map((item) {
          return CategoryIngredientItem(
            maNguyenLieu: item.maNguyenLieu,
            tenNguyenLieu: item.tenNguyenLieu,
            hinhAnh: item.hinhAnh,
            price: _formatPrice(item.giaCuoi, item.giaGoc),
            originalPrice: _formatOriginalPrice(item.giaGoc, item.giaCuoi),
            hasDiscount: _hasDiscount(item.giaGoc, item.giaCuoi),
            tenNhomNguyenLieu: item.tenNhomNguyenLieu,
            soGianHang: item.soGianHang,
          );
        }).toList();
        hasMore = response.meta.hasNext;
      } else {
        return;
      }

      emit(currentState.copyWith(
        ingredients: [...currentState.ingredients, ...newIngredients],
        currentPage: nextPage,
        hasMore: hasMore,
        isLoadingMore: false,
      ));
    } catch (e) {
      debugPrint('❌ [CategoryIngredientCubit] Load more error: $e');
      if (!isClosed && state is CategoryIngredientLoaded) {
        emit((state as CategoryIngredientLoaded).copyWith(isLoadingMore: false));
      }
    }
  }

  /// Refresh data
  Future<void> refresh() async {
    if (state is CategoryIngredientLoaded) {
      final currentState = state as CategoryIngredientLoaded;
      await loadIngredientsByCategory(
        currentState.categoryId,
        currentState.categoryName,
      );
    }
  }

  CategoryIngredientItem _mapEntity(IngredientEntity entity) {
    final finalVal = entity.finalPrice ?? entity.originalPrice ?? 0;
    final originalVal = entity.originalPrice;
    final hasDiscount = originalVal != null &&
        entity.finalPrice != null &&
        originalVal > entity.finalPrice!;
    return CategoryIngredientItem(
      maNguyenLieu: entity.id,
      tenNguyenLieu: entity.name,
      hinhAnh: entity.imageUrl,
      price: finalVal > 0 ? PriceFormatter.formatPrice(finalVal) : '0đ',
      originalPrice:
          hasDiscount ? PriceFormatter.formatPrice(originalVal) : null,
      hasDiscount: hasDiscount,
      tenNhomNguyenLieu: entity.categoryName,
      soGianHang: entity.stallCount,
    );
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
}
