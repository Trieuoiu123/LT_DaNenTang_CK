import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/dependency/injection.dart';
import '../../../../../core/services/auth/auth_service.dart';
import '../../../../../core/services/market_manager_service.dart';
import '../../../../../core/services/user_profile_service.dart';
import '../../../../auth/domain/usecases/change_password_usecase.dart';
import 'admin_user_state.dart';

class AdminUserCubit extends Cubit<AdminUserState> {
  final AuthService _authService;
  final UserProfileService _profileService;
  final MarketManagerService _marketManagerService;
  final ChangePasswordUseCase? _changePasswordUseCase;

  AdminUserCubit({
    AuthService? authService,
    UserProfileService? profileService,
    MarketManagerService? marketManagerService,
    ChangePasswordUseCase? changePasswordUseCase,
  })  : _authService = authService ??
            (isDependencyRegistered<AuthService>()
                ? getIt<AuthService>()
                : AuthService()),
        _profileService = profileService ??
            (isDependencyRegistered<UserProfileService>()
                ? getIt<UserProfileService>()
                : UserProfileService()),
        _marketManagerService = marketManagerService ??
            (isDependencyRegistered<MarketManagerService>()
                ? getIt<MarketManagerService>()
                : MarketManagerService()),
        _changePasswordUseCase = changePasswordUseCase ??
            (isDependencyRegistered<ChangePasswordUseCase>()
                ? getIt<ChangePasswordUseCase>()
                : null),
        super(const AdminUserState());

  Future<void> loadUserData() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      String managerName = 'Quản lý chợ';
      String email = '';
      String phone = '';
      String marketName = 'Chợ trung tâm';
      String marketLocation = 'Đang cập nhật';

      try {
        final user = await _authService.getCurrentUser();
        managerName =
            user.tenNguoiDung.isNotEmpty ? user.tenNguoiDung : user.tenDangNhap;
        email = user.tenDangNhap.contains('@')
            ? user.tenDangNhap
            : '${user.tenDangNhap}@dngo.local';
        phone = user.sdt ?? '';
      } catch (_) {
        final cached = await _authService.getUserData();
        if (cached != null) {
          managerName = (cached.tenNguoiDung?.isNotEmpty == true)
              ? cached.tenNguoiDung!
              : cached.tenDangNhap;
          email = cached.tenDangNhap.contains('@')
              ? cached.tenDangNhap
              : '${cached.tenDangNhap}@dngo.local';
        }
        try {
          final profile = await _profileService.getProfile();
          phone = profile.data.sdt ?? phone;
        } catch (_) {}
      }

      try {
        final marketInfo = await _marketManagerService.getMarketInfo();
        if (marketInfo.data != null) {
          marketName = marketInfo.data!.tenCho;
          marketLocation = marketInfo.data!.diaChi;
        }
      } catch (_) {
        // Giữ thông tin mặc định nếu endpoint chợ tạm thời không phản hồi
      }

      if (isClosed) return;
      emit(state.copyWith(
        isLoading: false,
        managerName: managerName,
        email: email,
        phone: phone,
        marketName: marketName,
        marketLocation: marketLocation,
      ));
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: 'Không thể tải thông tin: $e',
        ));
      }
    }
  }

  Future<void> updateProfile({
    String? managerName,
    String? email,
    String? phone,
  }) async {
    try {
      await _profileService.updateProfile(
        tenNguoiDung: managerName ?? state.managerName,
        sdt: phone ?? state.phone,
      );
    } catch (_) {
      // Vẫn cập nhật state local nếu server offline
    }

    if (!isClosed) {
      emit(state.copyWith(
        managerName: managerName ?? state.managerName,
        email: email ?? state.email,
        phone: phone ?? state.phone,
      ));
    }
  }

  Future<bool> changePassword(String oldPassword, String newPassword) async {
    if (newPassword.length < 6) {
      emit(state.copyWith(
        errorMessage: 'Mật khẩu mới phải có ít nhất 6 ký tự',
      ));
      return false;
    }

    try {
      if (_changePasswordUseCase != null) {
        await _changePasswordUseCase(
          ChangePasswordParams(
            oldPassword: oldPassword,
            newPassword: newPassword,
          ),
        );
      }
      return true;
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Không thể đổi mật khẩu: $e'));
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
  }
}
