import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/dependency/injection.dart';
import '../../../../core/services/favorite_stall_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/buyer_loading.dart';
import 'shop_cubit.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../../core/config/route_name.dart';
import '../../../../core/widgets/ingredient_grid_card.dart';

class ShopPage extends StatefulWidget {
  final String shopId;

  const ShopPage({
    super.key,
    required this.shopId,
  });

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  bool _isFavoriteStall = false;
  late final FavoriteStallService _favoriteService =
      isDependencyRegistered<FavoriteStallService>()
          ? getIt<FavoriteStallService>()
          : FavoriteStallService();

  @override
  void initState() {
    super.initState();
    context.read<ShopCubit>().loadShop(widget.shopId);
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    final fav = await _favoriteService.isFavorite(widget.shopId);
    if (mounted) {
      setState(() => _isFavoriteStall = fav);
    }
  }

  Future<void> _toggleFavorite(String shopName) async {
    final nowFav = await _favoriteService.toggleFavoriteStall(widget.shopId);
    if (!mounted) return;
    setState(() => _isFavoriteStall = nowFav);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nowFav
              ? 'Đã thêm "$shopName" vào Sạp ruột!'
              : 'Đã bỏ "$shopName" khỏi Sạp ruột.',
        ),
        backgroundColor: nowFav ? AppColors.primaryLight : Colors.grey.shade700,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: BlocBuilder<ShopCubit, ShopState>(
        builder: (context, state) {
          if (state is ShopLoading) {
            
              return const BuyerLoading(
              message: 'Đang tải gian hàng...',
            );

          }

          if (state is ShopFailure) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(state.errorMessage, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<ShopCubit>().loadShop(widget.shopId),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }

          if (state is ShopLoaded) {
            return _buildShopPage(context, state);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildShopPage(BuildContext context, ShopLoaded state) {
    return CustomScrollView(
      slivers: [
        // App bar
        SliverAppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          pinned: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            state.shopInfo.shopName,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isFavoriteStall ? Icons.favorite : Icons.favorite_border,
                color: _isFavoriteStall ? const Color(0xFFE11D48) : Colors.black,
              ),
              tooltip: 'Lưu Sạp ruột',
              onPressed: () => _toggleFavorite(state.shopInfo.shopName),
            ),
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline, color: Colors.black),
              tooltip: 'Hỏi sạp',
              onPressed: () => Navigator.pushNamed(
                context,
                RouteName.chat,
                arguments: {
                  'stallId': state.shopInfo.shopId,
                  'stallName': state.shopInfo.shopName,
                },
              ),
            ),
          ],
        ),

        if (!state.shopInfo.isOpen)
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.accentOrangeSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.accentOrange.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.pause_circle_outline,
                      color: AppColors.accentOrange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sạp đang tạm nghỉ hoặc hết hàng trong buổi. Bạn có thể bấm Tim lưu sạp hoặc nhắn Hỏi sạp trước!',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Shop header với banner và avatar
        SliverToBoxAdapter(
          child: _buildShopHeader(context, state.shopInfo),
        ),

        // Shop info section
        SliverToBoxAdapter(
          child: _buildShopInfoSection(context, state.shopInfo),
        ),

        // Products section title
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Sản phẩm',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF202020),
              ),
            ),
          ),
        ),

        // Products grid using IngredientGridCard
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.7,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = state.products[index];
                final isOpen = state.shopInfo.isOpen;
                return IngredientGridCard(
                  name: product.productName,
                  price: PriceFormatter.formatPrice(product.price),
                  imagePath: product.productImage,
                  isShopOpen: isOpen,
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      RouteName.ingredientDetail,
                      arguments: {
                        'maNguyenLieu': product.productId,
                        'maGianHang': product.shopId,
                      },
                    );
                  },
                  onAddToCart: !isOpen
                      ? null
                      : () async {
                          final success = await context
                              .read<ShopCubit>()
                              .addToCart(product.productId, 1);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success
                                    ? 'Đã thêm ${product.productName} vào giỏ'
                                    : 'Không thể thêm vào giỏ hàng'),
                                backgroundColor: success
                                    ? const Color(0xFF00B40F)
                                    : Colors.red,
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                  onBuyNow: !isOpen
                      ? null
                      : () {
                          // Navigate to payment with buy now
                          Navigator.pushNamed(
                            context,
                            RouteName.payment,
                            arguments: {
                              'isBuyNow': true,
                              'maNguyenLieu': product.productId,
                              'tenNguyenLieu': product.productName,
                              'maGianHang': product.shopId,
                              'hinhAnh': product.productImage,
                              'gia': product.price.toString(),
                              'soLuong': 1,
                            },
                          );
                        },
                );
              },
              childCount: state.products.length,
            ),
          ),
        ),

        // Bottom padding
        const SliverToBoxAdapter(
          child: SizedBox(height: 24),
        ),
      ],
    );
  }

  /// Header với banner xanh và avatar + tên shop đè lên
  Widget _buildShopHeader(BuildContext context, ShopInfo shopInfo) {
    return SizedBox(
      height: 200,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Banner màu xanh lá
          Container(
            height: 140,
            width: double.infinity,
            color: const Color(0xFF00B40F),
          ),

          // Avatar và thông tin shop
          Positioned(
            left: 16,
            right: 16,
            top: 100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _buildShopImage(shopInfo.shopImage),
                  ),
                ),
                const SizedBox(width: 12),
                // Shop name và rating
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 45),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shopInfo.shopName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF202020),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star,
                                color: Color(0xFFFFB800), size: 16),
                            const SizedBox(width: 4),
                            Text(
                              shopInfo.shopRating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF202020),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(${shopInfo.reviewCount} đánh giá)',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF8E8E93),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  /// Shop info section với stats và location
  Widget _buildShopInfoSection(BuildContext context, ShopInfo shopInfo) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stats row
          Row(
            children: [
              _buildStatItem(
                Icons.inventory_2_outlined,
                '${shopInfo.productCount}',
                'Sản phẩm',
              ),
              const SizedBox(width: 24),
              _buildStatItem(
                Icons.rate_review_outlined,
                '${shopInfo.reviewCount}',
                'Đánh giá',
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),

          // Location
          if (shopInfo.cho != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on,
                  color: Color(0xFF00B40F),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shopInfo.cho!.tenCho,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF202020),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${shopInfo.viTri} - ${shopInfo.cho!.diaChi}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF8E8E93),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF00B40F), size: 20),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF202020),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF8E8E93),
          ),
        ),
      ],
    );
  }

  Widget _buildShopImage(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return Container(
        color: const Color(0xFFF5F5F5),
        child: const Icon(Icons.store, size: 40, color: Color(0xFF8E8E93)),
      );
    }

    if (imagePath.startsWith('http')) {
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          color: const Color(0xFFF5F5F5),
          child: const Icon(Icons.store, size: 40, color: Color(0xFF8E8E93)),
        ),
      );
    }

    return Image.asset(
      imagePath,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: const Color(0xFFF5F5F5),
        child: const Icon(Icons.store, size: 40, color: Color(0xFF8E8E93)),
      ),
    );
  }
}
