import '../../../../../core/usecase/usecase.dart';
import '../entities/ingredient_entity.dart';
import '../repositories/ingredient_repository.dart';

class GetIngredientDetailUseCase implements UseCase<IngredientEntity, String> {
  final IngredientRepository _repository;

  const GetIngredientDetailUseCase(this._repository);

  @override
  Future<IngredientEntity> call(String ingredientId) {
    return _repository.getIngredientDetail(ingredientId);
  }
}
