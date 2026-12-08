import '../../../../../core/offline/local_database_service.dart';
import '../models/ingredient_dto.dart';

class LocalIngredientDataSource {
  static const String _categoriesCollection = 'categories';
  static const String _ingredientsCollection = 'ingredients';

  final LocalDatabaseService _localDb;

  LocalIngredientDataSource(this._localDb);

  Future<void> cacheCategories(List<CategoryDto> categories) async {
    await _localDb.putCache(
      key: 'categories_list',
      collection: _categoriesCollection,
      payload: {'items': categories.map((e) => e.toJson()).toList()},
    );
  }

  Future<List<CategoryDto>> getCachedCategories() async {
    final data = await _localDb.getCache('categories_list');
    final items = data?['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => CategoryDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> cacheIngredients(
    List<IngredientDto> ingredients, {
    String? categoryId,
  }) async {
    final key = categoryId != null && categoryId.isNotEmpty
        ? 'ingredients_cat_$categoryId'
        : 'ingredients_all';
    await _localDb.putCache(
      key: key,
      collection: _ingredientsCollection,
      payload: {'items': ingredients.map((e) => e.toJson()).toList()},
    );
    for (final item in ingredients) {
      await _localDb.putCache(
        key: 'ingredient_${item.id}',
        collection: 'ingredient_detail',
        payload: item.toJson(),
      );
    }
  }

  Future<List<IngredientDto>> getCachedIngredients({String? categoryId}) async {
    final key = categoryId != null && categoryId.isNotEmpty
        ? 'ingredients_cat_$categoryId'
        : 'ingredients_all';
    final data = await _localDb.getCache(key);
    final items = data?['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => IngredientDto.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> cacheIngredientDetail(IngredientDto detail) async {
    await _localDb.putCache(
      key: 'ingredient_${detail.id}',
      collection: 'ingredient_detail',
      payload: detail.toJson(),
    );
  }

  Future<IngredientDto?> getCachedIngredientDetail(String id) async {
    final data = await _localDb.getCache('ingredient_$id');
    if (data == null) return null;
    return IngredientDto.fromJson(data);
  }
}
