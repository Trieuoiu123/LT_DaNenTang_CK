import '../../../../core/usecase/usecase.dart';
import '../entities/auth_user_entity.dart';
import '../repositories/auth_repository.dart';

class RegisterParams {
  final String username;
  final String password;
  final String fullName;
  final String role;
  final String gender;
  final String phone;
  final String address;
  final String? stallName;
  final String? marketId;

  const RegisterParams({
    required this.username,
    required this.password,
    required this.fullName,
    this.role = 'nguoi_mua',
    this.gender = 'M',
    this.phone = '0123456789',
    this.address = 'Chưa cập nhật',
    this.stallName,
    this.marketId,
  });
}

class RegisterUseCase implements UseCase<AuthUserEntity, RegisterParams> {
  final AuthRepository _repository;

  const RegisterUseCase(this._repository);

  @override
  Future<AuthUserEntity> call(RegisterParams params) {
    return _repository.register(
      username: params.username,
      password: params.password,
      fullName: params.fullName,
      role: params.role,
      gender: params.gender,
      phone: params.phone,
      address: params.address,
      stallName: params.stallName,
      marketId: params.marketId,
    );
  }
}
