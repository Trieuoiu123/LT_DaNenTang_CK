import 'package:dngo/core/models/market_info_model.dart';
import 'package:dngo/core/models/seller_list_model.dart';
import 'package:dngo/core/models/user_model.dart';
import 'package:dngo/core/services/auth/auth_response.dart';
import 'package:dngo/core/services/auth/auth_service.dart';
import 'package:dngo/core/services/market_manager_service.dart';
import 'package:dngo/core/services/user_profile_service.dart';
import 'package:dngo/feature/admin/home/presentation/cubit/admin_home_cubit.dart';
import 'package:dngo/feature/admin/market/presentation/cubit/market_info_cubit.dart';
import 'package:dngo/feature/admin/user/presentation/cubit/admin_user_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockMarketManagerService extends Mock implements MarketManagerService {}

class MockAuthService extends Mock implements AuthService {}

class MockUserProfileService extends Mock implements UserProfileService {}

void main() {
  late MockMarketManagerService mockMarketService;
  late MockAuthService mockAuthService;
  late MockUserProfileService mockProfileService;

  setUp(() {
    mockMarketService = MockMarketManagerService();
    mockAuthService = MockAuthService();
    mockProfileService = MockUserProfileService();

    when(() => mockMarketService.getMarketInfo()).thenAnswer(
      (_) async => MarketInfoResponse(
        success: true,
        data: MarketInfoModel(
          maCho: 'C01',
          tenCho: 'Chợ Bến Thành',
          maKhuVuc: 'KV01',
          khuVuc: 'Quận 1',
          diaChi: 'Phường Bến Thành, Quận 1',
          hinhAnh: '',
          gridCellWidth: 100,
          gridCellHeight: 100,
          gridColumns: 10,
          gridRows: 10,
        ),
      ),
    );

    when(() => mockMarketService.getSellers(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        )).thenAnswer(
      (_) async => SellerListResponse(
        success: true,
        sellers: [
          SellerInfo(
            maNguoiDung: 'S1',
            tenNguoiDung: 'Cô Ba',
            tinhTrang: false, // active
          ),
          SellerInfo(
            maNguoiDung: 'S2',
            tenNguoiDung: 'Chú Tư',
            tinhTrang: true, // locked
          ),
        ],
        pagination: SellerPagination(page: 1, limit: 100, total: 2, totalPages: 1),
      ),
    );
  });

  group('Admin Cubits', () {
    test('AdminHomeCubit loads market stats and seller active/locked counts',
        () async {
      when(() => mockAuthService.getUserData()).thenAnswer(
        (_) async => UserData(
          sub: 'ADMIN_001',
          maNguoiDung: 'ADMIN_001',
          vaiTro: 'quan_ly_cho',
          tenDangNhap: 'admin',
          tenNguoiDung: 'Ban Quản Lý Chợ',
        ),
      );

      final cubit = AdminHomeCubit(
        service: mockMarketService,
        authService: mockAuthService,
      );
      await cubit.loadData();

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.marketLocation, 'Chợ Bến Thành');
      expect(cubit.state.activeSellers, 1);
      expect(cubit.state.lockedSellers, 1);
      expect(cubit.state.managerName, 'Ban Quản Lý Chợ');
      await cubit.close();
    });

    test('MarketInfoCubit loads MarketInfoModel into state', () async {
      final cubit = MarketInfoCubit(service: mockMarketService);
      await cubit.loadMarketInfo();

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.marketInfo?.maCho, 'C01');
      expect(cubit.state.marketInfo?.tenCho, 'Chợ Bến Thành');
      await cubit.close();
    });

    test('AdminUserCubit loads manager profile and market location', () async {
      when(() => mockAuthService.getCurrentUser()).thenAnswer(
        (_) async => UserModel(
          maNguoiDung: 'ADMIN_001',
          tenDangNhap: 'admin@dngo.local',
          tenNguoiDung: 'Trưởng BQL Chợ',
          vaiTro: 'quan_ly_cho',
        ),
      );
      when(() => mockProfileService.getProfile())
          .thenThrow(Exception('skip remote profile in unit test'));

      final cubit = AdminUserCubit(
        authService: mockAuthService,
        profileService: mockProfileService,
        marketManagerService: mockMarketService,
      );
      await cubit.loadUserData();

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.managerName, 'Trưởng BQL Chợ');
      expect(cubit.state.email, 'admin@dngo.local');
      expect(cubit.state.marketName, 'Chợ Bến Thành');
      await cubit.close();
    });
  });
}
