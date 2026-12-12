import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../widgets/market_showcase_strip.dart';
import '../../../../../core/config/route_name.dart';
import '../../../../../core/services/home_state_service.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/widgets/home/chat_message_widget.dart';
import '../../../../../core/widgets/home/home_search_bar.dart';
import '../../../../../core/widgets/home/typing_indicator.dart';
import '../../../../../core/widgets/notification_bell_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: HomeStateService.getOrCreateHomeCubit(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleAddFlashSale(BuildContext context, dynamic item) async {
    final ok = await context.read<HomeCubit>().addFlashSaleToCart(item);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.primaryLight : Colors.red,
        content: Text(
          ok
              ? 'Đã thêm ${item.name} (-${item.discountPercent}%) vào giỏ hàng'
              : 'Không thể thêm vào giỏ hàng, vui lòng thử lại',
        ),
      ),
    );
  }

  Future<void> _handleAddMealCombo(BuildContext context, dynamic combo) async {
    final added = await context.read<HomeCubit>().addMealComboToCart(combo);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: added > 0 ? AppColors.primaryLight : Colors.red,
        content: Text(
          added > 0
              ? 'Đã bỏ $added nguyên liệu của "${combo.title}" vào giỏ hàng'
              : 'Không thể thêm mâm cơm vào giỏ hàng, vui lòng thử lại',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    return Scaffold(
      backgroundColor: AppColors.mintSurface,
      body: BlocConsumer<HomeCubit, HomeState>(
        listenWhen: (prev, curr) =>
            prev.chatMessages.length != curr.chatMessages.length ||
            prev.isTyping != curr.isTyping,
        listener: (context, state) => _scrollToBottom(),
        builder: (context, state) {
          return SafeArea(
            child: Column(
              children: [
                _buildHeroHeader(context, state),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Column(
                      children: [
                        MarketShowcaseStrip(
                          flashSales: state.flashSales,
                          budgetCombos: state.budgetCombos,
                          favoriteStalls: state.favoriteStalls,
                          recentItems: state.recentItems,
                          addingSaleId: state.addingSaleId,
                          addingComboId: state.addingComboId,
                          onAddFlashSale: (item) =>
                              _handleAddFlashSale(context, item),
                          onAddMealCombo: (combo) =>
                              _handleAddMealCombo(context, combo),
                          onAskAiAboutCombo: (combo) {
                            context.read<HomeCubit>().sendMessage(combo.aiPrompt);
                            _scrollToBottom();
                          },
                          onAddRecentItem: (item) async {
                            final ok = await context
                                .read<HomeCubit>()
                                .addRecentItemToCart(item);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor:
                                    ok ? AppColors.primaryLight : Colors.red,
                                content: Text(
                                  ok
                                      ? 'Đã mua lại ${item.name}'
                                      : 'Không thể thêm ${item.name} vào giỏ',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        Expanded(child: _buildAiChatBox(context, state)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context, HomeState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryLight, AppColors.secondaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DNGO Xin chào!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Fraunces',
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      size: 14,
                      color: Color(0xFFD1FAE5),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Chợ Bến Thành • Giao tận nơi & Ghé chợ lấy',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.92),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () =>
                  Navigator.pushNamed(context, RouteName.buyerMarketMap),
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.all(9),
                child: Icon(
                  Icons.grid_view_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, RouteName.aiScanner),
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.document_scanner_rounded,
                      size: 17,
                      color: AppColors.primaryLight,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Quét AI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const NotificationBellButton(
            iconColor: AppColors.primaryLight,
            backgroundColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildAiChatBox(BuildContext context, HomeState state) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mintBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.mintSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Trợ lý AI Đầu Bếp & Gợi ý đi chợ',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forestInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.mintSurface),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ListView.builder(
                controller: _scrollController,
                itemCount: state.chatMessages.length + (state.isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (state.isTyping && index == state.chatMessages.length) {
                    return const TypingIndicator();
                  }
                  return ChatMessageWidget(
                    message: state.chatMessages[index],
                    onOptionTap: (option) =>
                        context.read<HomeCubit>().selectOption(option),
                    onRetryTap: (failedText) =>
                        context.read<HomeCubit>().retryLastMessage(failedText),
                    onMenuSelected: (menuText) {
                      context.read<HomeCubit>().sendMessage(menuText);
                      _scrollToBottom();
                    },
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: HomeSearchBar(
              controller: _searchController,
              onChanged: (value) =>
                  context.read<HomeCubit>().updateSearchQuery(value),
              onSubmitted: () {
                context.read<HomeCubit>().performSearch();
                _searchController.clear();
              },
              onSendPressed: () {
                if (_searchController.text.isNotEmpty) {
                  context.read<HomeCubit>().performSearch();
                  _searchController.clear();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
