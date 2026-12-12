import '../../../../core/error/app_exception.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class SendPasswordResetUseCase implements UseCase<void, String> {
  final AuthRepository _repository;

  const SendPasswordResetUseCase(this._repository);

  @override
  Future<void> call(String email) async {
    final trimmed = email.trim();
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(trimmed)) {
      throw ValidationException(message: 'Vui lòng nhập địa chỉ email hợp lệ.');
    }
    return _repository.sendPasswordResetEmail(trimmed);
  }
}
