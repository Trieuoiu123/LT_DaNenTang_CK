import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/dependency/injection.dart';
import '../../../../core/services/auth/auth_service.dart';
import '../../../../core/error/app_exception.dart';
import '../../../auth/domain/usecases/register_usecase.dart';

part 'signup_state.dart';

/// SignUp Cubit quản lý logic nghiệp vụ của màn hình đăng ký
class SignUpCubit extends Cubit<SignUpState> {
  final RegisterUseCase? _registerUseCase;
  final AuthService? _authService;

  SignUpCubit({
    RegisterUseCase? registerUseCase,
    AuthService? authService,
  })  : _registerUseCase = registerUseCase ??
            (authService == null && isDependencyRegistered<RegisterUseCase>()
                ? getIt<RegisterUseCase>()
                : null),
        _authService = authService ??
            (registerUseCase == null && isDependencyRegistered<AuthService>()
                ? getIt<AuthService>()
                : null),
        super(SignUpInitial());

  bool _isPasswordVisible = false;
  String _selectedRole = 'nguoi_mua';
  String _selectedMarketId = 'C01';

  bool get isPasswordVisible => _isPasswordVisible;
  String get selectedRole => _selectedRole;
  String get selectedMarketId => _selectedMarketId;

  /// Cập nhật vai trò
  void setRole(String role) {
    _selectedRole = role;
    emit(SignUpRoleChanged(role: _selectedRole));
  }

  /// Cập nhật chợ đăng ký cho Người bán / Shipper
  void setMarketId(String marketId) {
    _selectedMarketId = marketId;
    emit(SignUpMarketChanged(marketId: _selectedMarketId));
  }

  /// Toggle hiển thị/ẩn mật khẩu
  void togglePasswordVisibility() {
    _isPasswordVisible = !_isPasswordVisible;
    emit(SignUpPasswordVisibilityChanged(isPasswordVisible: _isPasswordVisible));
  }

  /// Validate tên
  String? validateName(String? name) {
    if (name == null || name.isEmpty) {
      return 'Vui lòng nhập tên';
    }
    
    if (name.length < 2) {
      return 'Tên phải có ít nhất 2 ký tự';
    }
    
    return null;
  }

  /// Validate số điện thoại
  String? validatePhone(String? phone) {
    if (phone == null || phone.isEmpty) {
      return 'Vui lòng nhập số điện thoại';
    }
    
    // Vietnamese phone number regex
    final phoneRegex = RegExp(r'^(0|\+84)[3|5|7|8|9][0-9]{8}$');
    
    if (!phoneRegex.hasMatch(phone)) {
      return 'Số điện thoại không hợp lệ';
    }
    
    return null;
  }

  /// Validate email hoặc username
  String? validateEmail(String? input) {
    final trimmed = input?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Vui lòng nhập tên đăng nhập hoặc email';
    }
    
    // Cho phép cả username và email
    // Username: ít nhất 3 ký tự, chỉ chứa chữ, số, gạch dưới, dấu chấm
    // Email: phải có @ và domain
    
    if (trimmed.length < 3) {
      return 'Tên đăng nhập phải có ít nhất 3 ký tự';
    }
    
    // Nếu có @, kiểm tra định dạng email
    if (trimmed.contains('@')) {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );
      
      if (!emailRegex.hasMatch(trimmed)) {
        return 'Email không hợp lệ';
      }
    } else {
      // Nếu không có @, kiểm tra định dạng username
      final usernameRegex = RegExp(r'^[a-zA-Z0-9._]+$');
      
      if (!usernameRegex.hasMatch(trimmed)) {
        return 'Tên đăng nhập chỉ chứa chữ, số, dấu chấm và gạch dưới';
      }
    }
    
    return null;
  }

  /// Validate password
  String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    
    if (password.length < 6) {
      return 'Mật khẩu phải có ít nhất 6 ký tự';
    }
    
    return null;
  }

  /// Validate nhập lại mật khẩu
  String? validateConfirmPassword(String? password, String? confirmPassword) {
    if (confirmPassword == null || confirmPassword.isEmpty) {
      return 'Vui lòng nhập lại mật khẩu';
    }
    
    if (password != confirmPassword) {
      return 'Mật khẩu nhập lại không khớp';
    }
    
    return null;
  }

  /// Xử lý đăng ký
  /// 
  /// Tham số:
  /// - username: Tên đăng nhập (email)
  /// - password: Mật khẩu
  /// - fullName: Tên đầy đủ của người dùng
  /// - role: Vai trò (mặc định: 'nguoi_mua')
  Future<bool> signUp({
    required String username,
    required String password,
    required String confirmPassword,
    required String fullName,
    String? role,
    String? stallName,
    String? marketId,
  }) async {
    final finalRole = role ?? _selectedRole;
    final finalMarketId = marketId ?? _selectedMarketId;
    
    // Validate inputs
    final usernameError = validateEmail(username);
    final passwordError = validatePassword(password);
    final confirmPasswordError = validateConfirmPassword(password, confirmPassword);
    final nameError = validateName(fullName);

    if (usernameError != null || passwordError != null || confirmPasswordError != null || nameError != null) {
      emit(SignUpValidationError(
        nameError: nameError,
        phoneError: null,
        emailError: usernameError,
        passwordError: passwordError,
        confirmPasswordError: confirmPasswordError,
      ));
      return false;
    }

    try {
      emit(SignUpLoading());

      // Gọi UseCase / AuthService đăng ký
      final String registeredUsername;
      final bool isApproved;
      if (_registerUseCase != null) {
        final user = await _registerUseCase(RegisterParams(
          username: username,
          password: password,
          fullName: fullName,
          role: finalRole,
          stallName: finalRole == 'nguoi_ban' ? stallName?.trim() : null,
          marketId: (finalRole == 'nguoi_ban' || finalRole == 'shipper')
              ? finalMarketId
              : null,
        ));
        registeredUsername = user.username;
        isApproved = user.isApproved;
      } else {
        final response = await _authService!.register(
          username: username,
          password: password,
          fullName: fullName,
          role: finalRole,
        );
        registeredUsername = response.data.tenDangNhap;
        isApproved = true;
      }

      if (!isClosed) {
        final isPartner = finalRole == 'nguoi_ban' || finalRole == 'shipper';
        final needsApproval = isPartner && !isApproved;
        emit(SignUpSuccess(
          message: needsApproval
              ? 'Đăng ký đối tác thành công! Hồ sơ của bạn đang chờ Ban quản lý chợ phê duyệt.'
              : 'Đăng ký thành công! Vui lòng đăng nhập bằng $registeredUsername',
          registeredEmail: registeredUsername,
          role: finalRole,
          isApproved: isApproved,
        ));
      }
      
      return true;
    } on ConflictException catch (e) {
      // Username đã tồn tại
      if (!isClosed) {
        emit(SignUpFailure(errorMessage: e.message));
      }
      return false;
    } on ValidationException catch (e) {
      // Dữ liệu không hợp lệ
      if (!isClosed) {
        emit(SignUpFailure(errorMessage: e.message));
      }
      return false;
    } on NetworkException catch (e) {
      // Lỗi mạng
      if (!isClosed) {
        emit(SignUpFailure(errorMessage: e.message));
      }
      return false;
    } on ServerException catch (e) {
      // Lỗi server
      if (!isClosed) {
        emit(SignUpFailure(errorMessage: e.message));
      }
      return false;
    } catch (e) {
      // Lỗi không xác định
      if (!isClosed) {
        emit(SignUpFailure(
          errorMessage: 'Đã có lỗi xảy ra: ${e.toString()}',
        ));
      }
      return false;
    }
  }

  /// Reset state về initial
  void resetState() {
    emit(SignUpInitial());
  }
}
