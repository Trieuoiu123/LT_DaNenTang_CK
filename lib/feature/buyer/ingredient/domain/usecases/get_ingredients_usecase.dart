import '../../../../../core/usecase/usecase.dart';
import '../entities/ingredient_entity.dart';
import '../repositories/ingredient_repository.dart';

class GetIngredientsParams {
  final int page;
  final int limit;
  final String? categoryId;
  final String? marketId;

  const GetIngredientsParams({
    this.page = 1,
    this.limit = 20,
    this.categoryId,
    this.marketId,
  });
}

class GetIngredientsUseCase
    implements UseCase<List<IngredientEntity>, GetIngredientsParams> {
  final IngredientRepository _repository;

  const GetIngredientsUseCase(this._repository);

  @override
  Future<List<IngredientEntity>> call(GetIngredientsParams params) {
    return _repository.getIngredients(
      page: params.page,
      limit: params.limit,
      categoryId: params.categoryId,
      marketId: params.marketId,
    );
  }
}
