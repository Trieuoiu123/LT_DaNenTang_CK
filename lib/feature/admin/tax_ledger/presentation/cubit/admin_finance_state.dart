import 'package:equatable/equatable.dart';
import '../../domain/entities/market_finance_entities.dart';

class AdminFinanceState extends Equatable {
  final String selectedMonth;
  final bool isLoading;
  final bool isSubmitting;
  final TaxOverviewSummaryEntity? taxOverview;
  final List<MarketLedgerEntryEntity> ledgerEntries;
  final String ledgerFilter; // 'all' | 'income' | 'expense'
  final String? errorMessage;
  final String? successMessage;

  const AdminFinanceState({
    required this.selectedMonth,
    this.isLoading = false,
    this.isSubmitting = false,
    this.taxOverview,
    this.ledgerEntries = const [],
    this.ledgerFilter = 'all',
    this.errorMessage,
    this.successMessage,
  });

  factory AdminFinanceState.initial() {
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return AdminFinanceState(selectedMonth: month);
  }

  List<MarketLedgerEntryEntity> get filteredLedger {
    switch (ledgerFilter) {
      case 'income':
        return ledgerEntries.where((e) => e.isIncome).toList();
      case 'expense':
        return ledgerEntries.where((e) => !e.isIncome).toList();
      default:
        return ledgerEntries;
    }
  }

  double get totalIncome => ledgerEntries
      .where((e) => e.isIncome)
      .fold<double>(0, (sum, e) => sum + e.amount);

  double get totalExpense => ledgerEntries
      .where((e) => !e.isIncome)
      .fold<double>(0, (sum, e) => sum + e.amount);

  double get netBalance => totalIncome - totalExpense;

  AdminFinanceState copyWith({
    String? selectedMonth,
    bool? isLoading,
    bool? isSubmitting,
    TaxOverviewSummaryEntity? taxOverview,
    List<MarketLedgerEntryEntity>? ledgerEntries,
    String? ledgerFilter,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return AdminFinanceState(
      selectedMonth: selectedMonth ?? this.selectedMonth,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      taxOverview: taxOverview ?? this.taxOverview,
      ledgerEntries: ledgerEntries ?? this.ledgerEntries,
      ledgerFilter: ledgerFilter ?? this.ledgerFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        selectedMonth,
        isLoading,
        isSubmitting,
        taxOverview,
        ledgerEntries,
        ledgerFilter,
        errorMessage,
        successMessage,
      ];
}
