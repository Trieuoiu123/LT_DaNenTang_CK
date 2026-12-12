import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/utils/app_logger.dart';
import '../models/auth_user_model.dart';

/// DataSource làm việc trực tiếp với Firebase Authentication & Firestore `users`.
class FirebaseAuthDataSource {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final LocalStorageService _localStorage;

  FirebaseAuthDataSource({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    required LocalStorageService localStorage,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _localStorage = localStorage;

  static const bool autoApprovePartners = bool.fromEnvironment(
    'AUTO_APPROVE_PARTNERS',
    defaultValue: false,
  );

  String _toFirebaseEmail(String usernameOrEmail) {
    final trimmed = usernameOrEmail.trim().toLowerCase();
    if (trimmed.contains('@')) return trimmed;
    return '$trimmed@dngo.local';
  }

  Future<AuthUserModel> login({
    required String username,
    required String password,
  }) async {
    final email = _toFirebaseEmail(username);
    try {
      AppLogger.info('🔐 [FIREBASE AUTH] Đang đăng nhập email: $email');
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw UnauthorizedException(message: 'Không tìm thấy phiên Firebase Auth');
      }

      final token = await fbUser.getIdToken();
      final doc = await _firestore.collection('users').doc(fbUser.uid).get();
      final model = doc.exists && doc.data() != null
          ? AuthUserModel.fromFirestore(fbUser.uid, doc.data()!, token: token)
          : AuthUserModel(
              uid: fbUser.uid,
              username: username.trim(),
              fullName: fbUser.displayName ?? username.trim(),
              role: 'nguoi_mua',
              token: token,
            );
      AppLogger.info(
        '🔐 [FIREBASE AUTH] Loaded profile uid=${fbUser.uid}, docExists=${doc.exists}, role=${model.role}, isApproved=${model.isApproved}',
      );

      await _persistSession(model);
      return model;
    } on FirebaseAuthException catch (e) {
      AppLogger.warning(
        '🔒 [FIREBASE AUTH] Lỗi đăng nhập code=${e.code}, email=$email',
      );
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<AuthUserModel> register({
    required String username,
    required String password,
    required String fullName,
    String role = 'nguoi_mua',
    String gender = 'M',
    String phone = '0123456789',
    String address = 'Chưa cập nhật',
    String? stallName,
    String? marketId,
  }) async {
    try {
      final cleanUsername = username.trim();
      final email = _toFirebaseEmail(cleanUsername);
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw ServerException(message: 'Không thể tạo tài khoản Firebase');
      }

      await fbUser.updateDisplayName(fullName);
      final token = await fbUser.getIdToken();
      const allowedSelfSignupRoles = {'nguoi_mua', 'nguoi_ban', 'shipper'};
      final normalizedRole =
          allowedSelfSignupRoles.contains(role) ? role : 'nguoi_mua';
      final isPartner =
          normalizedRole == 'nguoi_ban' || normalizedRole == 'shipper';
      final initialApproved = isPartner ? autoApprovePartners : true;
      final cleanStallName = stallName?.trim();
      final cleanMarketId =
          (marketId ?? '').trim().isEmpty ? 'C01' : marketId!.trim();

      final profileData = <String, dynamic>{
        'uid': fbUser.uid,
        'username': cleanUsername,
        'email': email,
        'fullName': fullName,
        'role': normalizedRole,
        if (isPartner) 'approved': initialApproved,
        if (normalizedRole == 'nguoi_ban' &&
            cleanStallName != null &&
            cleanStallName.isNotEmpty)
          'stallName': cleanStallName,
        if (isPartner) 'marketId': cleanMarketId,
        'gender': gender,
        'phone': phone,
        'address': address,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      try {
        await _firestore.collection('users').doc(fbUser.uid).set(profileData);
      } on FirebaseException catch (e) {
        try {
          await fbUser.delete();
        } catch (_) {}
        final hint = e.code == 'permission-denied'
            ? 'Vui lòng Publish file firestore.rules mới nhất lên Firebase Console -> Firestore Database -> Rules.'
            : (e.message ?? 'Lỗi cơ sở dữ liệu');
        throw ServerException(
          message:
              'Không thể lưu hồ sơ người dùng lên Firestore (${e.code}): $hint',
        );
      }

      final model = AuthUserModel(
        uid: fbUser.uid,
        username: cleanUsername,
        fullName: fullName,
        role: normalizedRole,
        phone: phone,
        address: address,
        gender: gender,
        token: token,
        isApproved: initialApproved,
        stallName: normalizedRole == 'nguoi_ban' ? cleanStallName : null,
        marketId: isPartner ? cleanMarketId : null,
      );
      await _persistSession(model);
      return model;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
    await _localStorage.removeToken();
    await _localStorage.removeRefreshToken();
    await _localStorage.removeUserData();
    await _localStorage.remove('is_logged_in');
    await _localStorage.remove('login_time');
    await _localStorage.remove('buyer_id');
    await _localStorage.remove('user_approved');
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final fbUser = _firebaseAuth.currentUser;
      final email = fbUser?.email;
      if (fbUser == null || email == null || email.isEmpty) {
        throw UnauthorizedException(message: 'Vui lòng đăng nhập lại để đổi mật khẩu.');
      }
      await fbUser.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: oldPassword),
      );
      await fbUser.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      throw ValidationException(message: 'Vui lòng nhập địa chỉ email.');
    }
    if (normalizedEmail.endsWith('@dngo.local')) {
      throw ValidationException(
        message:
            'Tài khoản đăng nhập bằng tên nội bộ không có email thật. Vui lòng liên hệ Ban quản lý chợ để đặt lại mật khẩu.',
      );
    }
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: normalizedEmail);
    } on FirebaseAuthException catch (e) {
      // Chống dò tài khoản (user enumeration): coi user-not-found như thành công
      if (e.code == 'user-not-found') {
        return;
      }
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<AuthUserModel?> getCurrentUser() async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null) return null;

    final token = await fbUser.getIdToken();
    final doc = await _firestore.collection('users').doc(fbUser.uid).get();
    if (doc.exists && doc.data() != null) {
      final model = AuthUserModel.fromFirestore(fbUser.uid, doc.data()!, token: token);
      await _persistSession(model);
      return model;
    }
    return AuthUserModel(
      uid: fbUser.uid,
      username: fbUser.email ?? fbUser.uid,
      fullName: fbUser.displayName ?? fbUser.email ?? 'Người dùng',
      role: 'nguoi_mua',
      token: token,
    );
  }

  Future<void> _persistSession(AuthUserModel model) async {
    if (model.token != null && model.token!.isNotEmpty) {
      await _localStorage.saveToken(model.token!);
    }
    await _localStorage.saveUserData(model.toUserJson());
    await _localStorage.setBool('is_logged_in', true);
    await _localStorage.setString('login_time', DateTime.now().toIso8601String());
    await _localStorage.setString('buyer_id', model.uid);
    await _localStorage.setBool('user_approved', model.isApproved);
  }

  AppException _mapFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return UnauthorizedException(message: 'Sai tên đăng nhập hoặc mật khẩu!');
      case 'email-already-in-use':
        return ConflictException(message: 'Tên đăng nhập hoặc email đã tồn tại!');
      case 'weak-password':
      case 'invalid-email':
        return ValidationException(message: 'Thông tin tài khoản không hợp lệ!');
      case 'network-request-failed':
        return NetworkException(message: 'Không có kết nối mạng');
      case 'requires-recent-login':
        return UnauthorizedException(
          message: 'Vui lòng đăng nhập lại để thực hiện thao tác này.',
        );
      case 'too-many-requests':
        return ServerException(
          message: 'Bạn đã thử quá nhiều lần, vui lòng thử lại sau.',
        );
      case 'operation-not-allowed':
        return ServerException(
          message:
              'Phương thức đăng ký Email/Mật khẩu chưa được bật trên Firebase Console!',
        );
      default:
        return ServerException(
          message: e.message ?? 'Lỗi xác thực Firebase (${e.code})',
        );
    }
  }
}
