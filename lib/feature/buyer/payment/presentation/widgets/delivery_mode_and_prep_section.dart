import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../cubit/payment_cubit.dart';

/// Danh sách điểm lấy hàng trực tiếp tại các chợ hỗ trợ DNGO.
const List<String> kPickupMarketPoints = [
  'Chợ Bến Thành — Cổng chính (Q.1, TP.HCM)',
  'Chợ Hàn — Cổng Trần Phú (Hải Châu, Đà Nẵng)',
  'Chợ Bắc Mỹ An — Khu A (Ngũ Hành Sơn, Đà Nẵng)',
];

/// Các tùy chọn sơ chế kiểu chợ Việt truyền thống.
const List<String> kVietnamesePrepOptions = [
  'Làm sạch cá, cắt khúc',
  'Xay thịt lẫn mỡ',
  'Nhặt sẵn rau',
  'Lấy quả chín ăn liền',
  'Tặng kèm hành ngò/ớt',
];

/// Khối chọn hình thức nhận hàng (Giao tận nơi / Ghé chợ lấy 0đ ship)
/// và tùy chọn sơ chế kiểu Việt trên trang Thanh toán.
class DeliveryModeAndPrepSection extends StatelessWidget {
  final DeliveryMode deliveryMode;
  final String selectedPickupMarket;
  final List<String> selectedPrepOptions;
  final ValueChanged<DeliveryMode> onDeliveryModeChanged;
  final ValueChanged<String> onPickupMarketChanged;
  final ValueChanged<String> onTogglePrepOption;

  const DeliveryModeAndPrepSection({
    super.key,
    required this.deliveryMode,
    required this.selectedPickupMarket,
    required this.selectedPrepOptions,
    required this.onDeliveryModeChanged,
    required this.onPickupMarketChanged,
    required this.onTogglePrepOption,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDeliveryModeSelector(),
        const SizedBox(height: 16),
        _buildPrepOptionsCard(),
      ],
    );
  }

  Widget _buildDeliveryModeSelector() {
    final isPickup = deliveryMode == DeliveryMode.marketPickup;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mintBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: AppColors.primaryLight,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Hình thức nhận hàng',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forestInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ModeChoiceCard(
                  title: 'Giao tận nơi',
                  subtitle: 'Shipper gom đủ sạp',
                  icon: Icons.delivery_dining_rounded,
                  isSelected: !isPickup,
                  onTap: () => onDeliveryModeChanged(DeliveryMode.homeDelivery),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ModeChoiceCard(
                  title: 'Ghé chợ lấy',
                  subtitle: 'Không cần gửi xe',
                  badgeText: '0đ ship',
                  icon: Icons.storefront_rounded,
                  isSelected: isPickup,
                  onTap: () => onDeliveryModeChanged(DeliveryMode.marketPickup),
                ),
              ),
            ],
          ),
          if (isPickup) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.mintSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.mintBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chọn điểm nhận tại cổng chợ:',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forestInk,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...kPickupMarketPoints.map((market) {
                    final selected = market == selectedPickupMarket;
                    return InkWell(
                      onTap: () => onPickupMarketChanged(market),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 18,
                              color: selected
                                  ? AppColors.primaryLight
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                market,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: AppColors.forestInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrepOptionsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mintBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.soup_kitchen_outlined,
                color: AppColors.accentOrange,
                size: 18,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Yêu cầu sơ chế kiểu chợ Việt (Miễn phí)',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forestInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Chọn nhanh để tiểu thương làm sẵn theo ý bạn',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kVietnamesePrepOptions.map((option) {
              final selected = selectedPrepOptions.contains(option);
              return FilterChip(
                selected: selected,
                onSelected: (_) => onTogglePrepOption(option),
                label: Text(option),
                selectedColor: AppColors.mintSurface,
                checkmarkColor: AppColors.primaryLight,
                backgroundColor: const Color(0xFFF8FAFC),
                side: BorderSide(
                  color: selected
                      ? AppColors.primaryLight
                      : const Color(0xFFE2E8F0),
                ),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.forestInk
                      : AppColors.textSecondaryLight,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ModeChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? badgeText;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.mintSurface : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primaryLight : const Color(0xFFE2E8F0),
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected
                      ? AppColors.primaryLight
                      : AppColors.textSecondaryLight,
                ),
                const Spacer(),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.forestInk : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
