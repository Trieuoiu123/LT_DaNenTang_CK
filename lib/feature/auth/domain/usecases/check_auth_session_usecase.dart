import '../../../../core/usecase/usecase.dart';
import '../entities/auth_user_entity.dart';
import '../repositories/auth_repository.dart';

class CheckAuthSessionUseCase
    implements UseCase<AuthSessionStatusEntity, NoParams> {
  final AuthRepository _repository;

  const CheckAuthSessionUseCase(this._repository);

  @override
  Future<AuthSessionStatusEntity> call(NoParams params) {
    return _repository.checkSession();
  }
}
