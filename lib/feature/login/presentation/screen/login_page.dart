import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/route_name.dart';
import '../../../../core/dependency/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/auth/auth_service.dart';
import '../cubit/login_cubit.dart';

/// Màn hình đăng nhập
/// 
/// Chức năng:
/// - Đăng nhập bằng email và mật khẩu
/// - Validate input
/// - Chuyển sang màn hình đăng ký
/// - Hiển thị/ẩn mật khẩu
class LoginPage extends StatelessWidget {
  final String? initialEmail;

  const LoginPage({super.key, this.initialEmail});

  static const String routeName = '/login';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => isDependencyRegistered<LoginCubit>()
          ? getIt<LoginCubit>()
          : LoginCubit(),
      child: LoginView(initialEmail: initialEmail),
    );
  }
}

/// View của màn hình đăng nhập
class LoginView extends StatefulWidget {
  final String? initialEmail;

  const LoginView({super.key, this.initialEmail});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginCubit, LoginState>(
      listener: (context, state) async {
        if (state is LoginSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.green,
            ),
          );

          final authService = getIt<AuthService>();
          final vaiTro = await authService.getUserRole();
          bool isApproved = true;
          if (vaiTro == 'nguoi_ban' || vaiTro == 'shipper') {
            try {
              isApproved = await authService.isUserApproved();
            } catch (_) {
              isApproved = true;
            }
          }
          if (!context.mounted) return;

          if ((vaiTro == 'nguoi_ban' || vaiTro == 'shipper') && !isApproved) {
            AppRouter.navigateAndRemoveUntil(context, RouteName.partnerPending);
          } else if (vaiTro == 'quan_ly_cho') {
            AppRouter.navigateAndRemoveUntil(context, RouteName.adminHome);
          } else if (vaiTro == 'nguoi_ban') {
            AppRouter.navigateAndRemoveUntil(context, RouteName.sellerMain);
          } else if (vaiTro == 'shipper') {
            AppRouter.navigateAndRemoveUntil(context, RouteName.shipperMain);
          } else {
            AppRouter.navigateAndRemoveUntil(context, RouteName.main);
          }
        } else if (state is LoginFailure) {
          // Show error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/img/splash_background.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            color: Colors.white.withValues(alpha: 0.3),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 40),
                    
                    // Logo
                    _buildLogo(),
                    
                    const SizedBox(height: 50),
                    
                    // Login Form Container
                    _buildLoginForm(),
                    
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Build logo
  Widget _buildLogo() {
    return Container(
      width: 206,
      height: 91,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/img/splash_logo.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  /// Build login form container
  Widget _buildLoginForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFDCF9E4).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF0272BA),
          width: 1,
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tab header
            _buildTabHeader(),
            
            const SizedBox(height: 40),
            
            // Email field
            _buildEmailField(),
            
            const SizedBox(height: 30),
            
            // Password field
            _buildPasswordField(),

            const SizedBox(height: 8),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  final raw = _emailController.text.trim();
                  AppRouter.navigateTo(
                    context,
                    RouteName.forgotPassword,
                    arguments: raw.contains('@') ? raw : null,
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF0272BA),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                ),
                child: const Text(
                  'Quên mật khẩu?',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
            
            // Login button
            _buildLoginButton(),
            
            const SizedBox(height: 24),
            
            // Register link
            _buildRegisterLink(),
          ],
        ),
      ),
    );
  }

  /// Build tab header (Đăng nhập / Đăng ký)
  Widget _buildTabHeader() {
    return Row(
      children: [
        // Đăng nhập tab (active)
        Expanded(
          child: Column(
            children: [
              const Text(
                'Đăng nhập',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF00B40F),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 2,
                width: 50,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF0606),
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(width: 50),
        
        // Đăng ký tab (inactive)
        Expanded(
          child: GestureDetector(
            onTap: () {
              // Navigate to SignUp page
              AppRouter.navigateTo(context, RouteName.register);
            },
            child: Text(
              'Đăng ký',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF00B40F).withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Build email field
  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF0272BA),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Icon
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Icon(
                  Icons.person_outline,
                  color: Colors.grey[600],
                  size: 24,
                ),
              ),
              
              // Text field
              Expanded(
                child: TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'Email đã đăng ký (hoặc username)',
                    hintStyle: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF5E5C5C),
                    ),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 0,
                      vertical: 14,
                    ),
                  ),
                  validator: (value) {
                    return context.read<LoginCubit>().validateEmail(value);
                  },
                ),
              ),
              
              const SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }

  /// Build password field
  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BlocBuilder<LoginCubit, LoginState>(
          builder: (context, state) {
            final cubit = context.read<LoginCubit>();
            final isPasswordVisible = cubit.isPasswordVisible;
            
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF0272BA),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  // Icon
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Icon(
                      Icons.lock_outline,
                      color: Colors.grey[600],
                      size: 24,
                    ),
                  ),
                  
                  // Text field
                  Expanded(
                    child: TextFormField(
                      controller: _passwordController,
                      obscureText: !isPasswordVisible,
                      decoration: const InputDecoration(
                        hintText: 'Mật khẩu',
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF5E5C5C),
                        ),
                        border: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: 14,
                        ),
                      ),
                      validator: (value) {
                        return cubit.validatePassword(value);
                      },
                    ),
                  ),
                  
                  // Toggle visibility button
                  IconButton(
                    onPressed: () {
                      cubit.togglePasswordVisibility();
                    },
                    icon: Icon(
                      isPasswordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  /// Build login button
  Widget _buildLoginButton() {
    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, state) {
        final isLoading = state is LoginLoading;
        
        return SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () {
                    if (_formKey.currentState!.validate()) {
                      context.read<LoginCubit>().login(
                            email: _emailController.text.trim(),
                            password: _passwordController.text,
                          );
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00B40F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 0,
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'Đăng nhập',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        );
      },
    );
  }

  /// Build register link
  Widget _buildRegisterLink() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Bạn mới biết đến DNGo? ',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              fontWeight: FontWeight.w400,
              color: Color(0xFF000000),
            ),
          ),
          GestureDetector(
            onTap: () {
              // Navigate to SignUp page
              AppRouter.navigateTo(context, RouteName.register);
            },
            child: const Text(
              'Đăng ký',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF00B40F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
