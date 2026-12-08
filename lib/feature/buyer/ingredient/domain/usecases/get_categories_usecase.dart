import '../../../../../core/usecase/usecase.dart';
import '../entities/ingredient_entity.dart';
import '../repositories/ingredient_repository.dart';

class GetCategoriesParams {
  final int page;
  final int limit;

  const GetCategoriesParams({this.page = 1, this.limit = 20});
}

class GetCategoriesUseCase
    implements UseCase<List<CategoryEntity>, GetCategoriesParams> {
  final IngredientRepository _repository;

  const GetCategoriesUseCase(this._repository);

  @override
  Future<List<CategoryEntity>> call(GetCategoriesParams params) {
    return _repository.getCategories(page: params.page, limit: params.limit);
  }
}
