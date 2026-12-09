import '../../../../core/error/app_exception.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class ChangePasswordParams {
  final String oldPassword;
  final String newPassword;

  const ChangePasswordParams({
    required this.oldPassword,
    required this.newPassword,
  });
}

class ChangePasswordUseCase implements UseCase<void, ChangePasswordParams> {
  final AuthRepository _repository;

  const ChangePasswordUseCase(this._repository);

  @override
  Future<void> call(ChangePasswordParams params) async {
    if (params.newPassword.length < 6) {
      throw ValidationException(
        message: 'Mật khẩu mới phải có ít nhất 6 ký tự',
      );
    }
    return _repository.changePassword(
      oldPassword: params.oldPassword,
      newPassword: params.newPassword,
    );
  }
}
