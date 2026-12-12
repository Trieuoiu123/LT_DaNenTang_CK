import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/dependency/injection.dart';
import '../../../../core/error/app_exception.dart';
import '../../../auth/domain/usecases/send_password_reset_usecase.dart';

part 'forgot_password_state.dart';

/// Cubit xử lý gửi email đặt lại mật khẩu.
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  final SendPasswordResetUseCase _sendPasswordResetUseCase;

  ForgotPasswordCubit({
    SendPasswordResetUseCase? sendPasswordResetUseCase,
  })  : _sendPasswordResetUseCase =
            sendPasswordResetUseCase ?? getIt<SendPasswordResetUseCase>(),
        super(const ForgotPasswordInitial());

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  String? validateEmail(String? email) {
    final trimmed = email?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Vui lòng nhập email đã đăng ký';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Email không hợp lệ';
    }
    return null;
  }

  Future<void> submit(String email) async {
    final trimmed = email.trim();
    final validationError = validateEmail(trimmed);
    if (validationError != null) {
      emit(ForgotPasswordFailure(message: validationError));
      return;
    }

    emit(const ForgotPasswordLoading());
    try {
      await _sendPasswordResetUseCase(trimmed);
      if (!isClosed) {
        emit(ForgotPasswordSuccess(email: trimmed));
      }
    } on AppException catch (e) {
      if (!isClosed) {
        emit(ForgotPasswordFailure(message: e.message));
      }
    } catch (e) {
      if (!isClosed) {
        emit(ForgotPasswordFailure(
          message: 'Không thể gửi email đặt lại mật khẩu: $e',
        ));
      }
    }
  }
}
