import 'package:get_it/get_it.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../services/auth/auth_service.dart';
import '../services/category_service.dart';
import '../services/mon_an_service.dart';
import '../services/nguyen_lieu_service.dart';
import '../services/gian_hang_service.dart';
import '../services/danh_muc_nguyen_lieu_service.dart';
import '../services/navigation_state_service.dart';
import '../services/khu_vuc_service.dart';
import '../services/cho_service.dart';
import '../services/chat_ai_service.dart';
import '../services/llm_chatbot_service.dart';
import '../services/search_service.dart';
import '../services/search_history_service.dart';
import '../services/cart_api_service.dart';
import '../services/geocoding_service.dart';
import '../services/market_manager_service.dart';
import '../services/order_service.dart';
import '../services/revenue_service.dart';
import '../services/review_api_service.dart';
import '../services/seller_order_service.dart';
import '../services/shop_api_service.dart';
import '../services/user_profile_service.dart';
import '../services/vnpay_service.dart';
import '../../feature/admin/home/presentation/cubit/admin_home_cubit.dart';
import '../../feature/admin/map/presentation/cubit/admin_map_cubit.dart';
import '../../feature/admin/market/presentation/cubit/market_info_cubit.dart';
import '../../feature/admin/seller/presentation/cubit/seller_management_cubit.dart';
import '../../feature/admin/user/presentation/cubit/admin_user_cubit.dart';
import '../../feature/buyer/cart/presentation/cubit/cart_cubit.dart';
import '../../feature/buyer/home/presentation/cubit/home_cubit.dart';
import '../../feature/buyer/ingredient/presentation/ingredient/cubit/ingredient_cubit.dart';
import '../../feature/buyer/order/presentation/order/cubit/order_cubit.dart';
import '../../feature/buyer/payment/presentation/cubit/payment_cubit.dart';
import '../../feature/buyer/product/presentation/cubit/product_cubit.dart';
import '../../feature/buyer/search/presentation/cubit/search_cubit.dart';
import '../../feature/buyer/shop/presentation/shop_cubit.dart';
import '../../feature/buyer/shops/presentation/cubit/all_shops_cubit.dart';
import '../../feature/login/presentation/cubit/login_cubit.dart';
import '../../feature/seller/main/presentation/cubit/seller_main_cubit.dart';
import '../../feature/seller/revenue/presentation/cubit/revenue_cubit.dart';
import '../../feature/signup/presentation/cubit/signup_cubit.dart';
import '../../feature/splash/presentation/cubit/splash_cubit.dart';
import '../utils/app_logger.dart';

/// Dependency Injection Container
/// Sử dụng GetIt để quản lý dependencies
final getIt = GetIt.instance;

/// Initialize all dependencies
Future<void> initDependencies() async {
  AppLogger.info('🚀 Initializing dependencies...');

  // ==================== Services ====================
  
  // Local Storage Service - Singleton
  final localStorageService = await LocalStorageService.getInstance();
  getIt.registerSingleton<LocalStorageService>(localStorageService);
  AppLogger.info('✅ LocalStorageService registered');

  // API Service - Singleton
  final apiService = ApiService(getIt<LocalStorageService>());
  getIt.registerSingleton<ApiService>(apiService);
  AppLogger.info('✅ ApiService registered');

  // Auth Service - Singleton
  final authService = AuthService(
    apiService: apiService,
    localStorage: getIt<LocalStorageService>(),
  );
  apiService.onUnauthorized = authService.handleUnauthorized;
  getIt.registerSingleton<AuthService>(authService);
  AppLogger.info('✅ AuthService registered');

  // Category Service - Singleton
  getIt.registerLazySingleton<CategoryService>(
    () => CategoryService(),
  );
  AppLogger.info('✅ CategoryService registered');

  // MonAn Service - Singleton
  getIt.registerLazySingleton<MonAnService>(
    () => MonAnService(),
  );
  AppLogger.info('✅ MonAnService registered');

  // NguyenLieu Service - Singleton
  getIt.registerLazySingleton<NguyenLieuService>(
    () => NguyenLieuService(),
  );
  AppLogger.info('✅ NguyenLieuService registered');

  // GianHang Service - Singleton
  getIt.registerLazySingleton<GianHangService>(
    () => GianHangService(),
  );
  AppLogger.info('✅ GianHangService registered');

  // DanhMucNguyenLieu Service - Singleton
  getIt.registerLazySingleton<DanhMucNguyenLieuService>(
    () => DanhMucNguyenLieuService(),
  );
  AppLogger.info('✅ DanhMucNguyenLieuService registered');

  // KhuVuc Service - Singleton
  getIt.registerLazySingleton<KhuVucService>(
    () => KhuVucService(getIt<AuthService>()),
  );
  AppLogger.info('✅ KhuVucService registered');

  // Cho Service - Singleton
  getIt.registerLazySingleton<ChoService>(
    () => ChoService(getIt<AuthService>()),
  );
  AppLogger.info('✅ ChoService registered');

  // ChatAI Service - Singleton
  getIt.registerLazySingleton<ChatAIService>(
    () => ChatAIService(),
  );
  AppLogger.info('✅ ChatAIService registered');

  // LLM Chatbot Service - Singleton
  getIt.registerLazySingleton<LlmChatbotService>(
    () => LlmChatbotService(chatAiService: getIt<ChatAIService>()),
  );
  AppLogger.info('âœ… LlmChatbotService registered');

  // Search Service - Singleton
  getIt.registerLazySingleton<SearchService>(
    () => SearchService(),
  );
  AppLogger.info('✅ SearchService registered');

  // SearchHistory Service - Singleton
  getIt.registerLazySingleton<SearchHistoryService>(
    () => SearchHistoryService(getIt<LocalStorageService>().prefs),
  );
  AppLogger.info('✅ SearchHistoryService registered');

  // Cart API Service - Singleton
  getIt.registerLazySingleton<CartApiService>(
    () => CartApiService(),
  );
  AppLogger.info('✅ CartApiService registered');

  // NavigationState Service - Singleton
  getIt.registerLazySingleton<NavigationStateService>(
    () => NavigationStateService(getIt<LocalStorageService>().prefs),
  );
  AppLogger.info('✅ NavigationStateService registered');

  // Additional Core Services
  getIt.registerLazySingleton<GeocodingService>(() => GeocodingService(apiService: apiService));
  getIt.registerLazySingleton<VNPayService>(() => VNPayService(apiService: apiService, authService: authService));
  getIt.registerLazySingleton<OrderService>(() => OrderService(apiService: apiService, authService: authService));
  getIt.registerLazySingleton<SellerOrderService>(() => SellerOrderService(apiService: apiService, authService: authService));
  getIt.registerLazySingleton<UserProfileService>(() => UserProfileService(apiService: apiService, authService: authService));
  getIt.registerLazySingleton<MarketManagerService>(() => MarketManagerService(apiService: apiService));
  getIt.registerLazySingleton<ReviewApiService>(() => ReviewApiService(apiService: apiService, authService: authService));
  getIt.registerLazySingleton<ShopApiService>(() => ShopApiService(apiService: apiService, authService: authService));
  getIt.registerLazySingleton<RevenueService>(() => RevenueService(apiService: apiService));

  // ==================== BLoCs / Cubits (Factories) ====================
  getIt.registerFactory<LoginCubit>(() => LoginCubit(authService: authService));
  getIt.registerFactory<SignUpCubit>(() => SignUpCubit());
  getIt.registerFactory<SplashCubit>(() => SplashCubit());
  getIt.registerFactory<HomeCubit>(() => HomeCubit());
  getIt.registerFactory<CartCubit>(
    () => CartCubit(
      cartApiService: getIt<CartApiService>(),
      nguyenLieuService: getIt<NguyenLieuService>(),
    ),
  );
  getIt.registerFactory<PaymentCubit>(
    () => PaymentCubit(geocodingService: getIt<GeocodingService>()),
  );
  getIt.registerFactory<ShopCubit>(() => ShopCubit());
  getIt.registerFactory<OrderCubit>(() => OrderCubit());
  getIt.registerFactory<SearchCubit>(() => SearchCubit());
  getIt.registerFactory<ProductCubit>(() => ProductCubit());
  getIt.registerFactory<IngredientCubit>(() => IngredientCubit());
  getIt.registerFactory<AllShopsCubit>(() => AllShopsCubit());
  getIt.registerFactory<AdminHomeCubit>(() => AdminHomeCubit());
  getIt.registerFactory<AdminMapCubit>(() => AdminMapCubit());
  getIt.registerFactory<MarketInfoCubit>(() => MarketInfoCubit());
  getIt.registerFactory<SellerManagementCubit>(() => SellerManagementCubit());
  getIt.registerFactory<AdminUserCubit>(() => AdminUserCubit());
  getIt.registerFactory<SellerMainCubit>(() => SellerMainCubit());
  getIt.registerFactory<SellerRevenueCubit>(
    () => SellerRevenueCubit(
      revenueService: getIt<RevenueService>(),
      orderService: getIt<SellerOrderService>(),
    ),
  );

  AppLogger.info('✅ All dependencies initialized successfully');
}

/// Clear all dependencies (useful for testing)
Future<void> clearDependencies() async {
  await getIt.reset();
  AppLogger.info('🧹 All dependencies cleared');
}

/// Check if a dependency is registered
bool isDependencyRegistered<T extends Object>() {
  return getIt.isRegistered<T>();
}

/// Get a registered dependency
T getDependency<T extends Object>() {
  return getIt<T>();
}

/// Unregister a specific dependency
void unregisterDependency<T extends Object>() {
  if (isDependencyRegistered<T>()) {
    getIt.unregister<T>();
    AppLogger.info('🗑️ ${T.toString()} unregistered');
  }
}
