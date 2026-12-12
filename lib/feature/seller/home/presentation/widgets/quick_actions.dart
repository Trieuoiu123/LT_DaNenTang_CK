import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/config/route_name.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_colors.dart';
import '../cubit/home_cubit.dart';
import 'create_flash_sale_sheet.dart';

class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chức năng nhanh',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildQuickActionItem(
              context,
              'Sản phẩm',
              Icons.inventory_2,
              const Color(0xFFE8F5E9),
              const Color(0xFF26CD3A),
              () => AppRouter.navigateTo(context, RouteName.sellerMain, arguments: 1),
            ),
            _buildQuickActionItem(
              context,
              'Đơn hàng',
              Icons.assignment,
              const Color(0xFFE3F2FD),
              const Color(0xFF0284C7),
              () => AppRouter.navigateTo(context, RouteName.sellerMain, arguments: 2),
            ),
            _buildQuickActionItem(
              context,
              'Thống kê',
              Icons.bar_chart,
              const Color(0xFFF1F8E9),
              const Color(0xFF059669),
              () => AppRouter.navigateTo(context, RouteName.sellerMain, arguments: 3),
            ),
            _buildQuickActionItem(
              context,
              'Flash Sale',
              Icons.local_fire_department,
              AppColors.accentOrangeSoft,
              AppColors.accentOrange,
              () {
                final homeState = context.read<SellerHomeCubit>().state;
                showCreateFlashSaleSheet(
                  context,
                  stallId: homeState.maGianHang,
                  stallName: homeState.shopName,
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionItem(
    BuildContext context,
    String label,
    IconData icon,
    Color bgColor,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
