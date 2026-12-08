import '../entities/ingredient_entity.dart';

abstract interface class IngredientRepository {
  Future<List<CategoryEntity>> getCategories({int page = 1, int limit = 20});

  Future<List<IngredientEntity>> getIngredients({
    int page = 1,
    int limit = 20,
    String? categoryId,
    String? marketId,
  });

  Future<IngredientEntity> getIngredientDetail(String ingredientId);
}
