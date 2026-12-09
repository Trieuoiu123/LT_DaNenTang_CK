import 'package:equatable/equatable.dart';
import '../../domain/entities/shipper_entities.dart';

class ShipperState extends Equatable {
  final int selectedTab;
  final String selectedMarketId;
  final bool isLoading;
  final bool isSubmitting;
  final List<ShipperOrderEntity> availableOrders;
  final List<ShipperOrderEntity> activeOrders;
  final List<ShipperOrderEntity> historyOrders;
  final ShipperWalletSummaryEntity? walletSummary;
  final String? errorMessage;
  final String? successMessage;

  const ShipperState({
    this.selectedTab = 0,
    this.selectedMarketId = 'ALL',
    this.isLoading = false,
    this.isSubmitting = false,
    this.availableOrders = const [],
    this.activeOrders = const [],
    this.historyOrders = const [],
    this.walletSummary,
    this.errorMessage,
    this.successMessage,
  });

  ShipperState copyWith({
    int? selectedTab,
    String? selectedMarketId,
    bool? isLoading,
    bool? isSubmitting,
    List<ShipperOrderEntity>? availableOrders,
    List<ShipperOrderEntity>? activeOrders,
    List<ShipperOrderEntity>? historyOrders,
    ShipperWalletSummaryEntity? walletSummary,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return ShipperState(
      selectedTab: selectedTab ?? this.selectedTab,
      selectedMarketId: selectedMarketId ?? this.selectedMarketId,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      availableOrders: availableOrders ?? this.availableOrders,
      activeOrders: activeOrders ?? this.activeOrders,
      historyOrders: historyOrders ?? this.historyOrders,
      walletSummary: walletSummary ?? this.walletSummary,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        selectedTab,
        selectedMarketId,
        isLoading,
        isSubmitting,
        availableOrders,
        activeOrders,
        historyOrders,
        walletSummary,
        errorMessage,
        successMessage,
      ];
}
