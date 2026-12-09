import 'package:equatable/equatable.dart';
import '../../domain/entities/ai_scan_result_entity.dart';

class AiScannerState extends Equatable {
  final AiScanMode mode;
  final bool isScanning;
  final bool isAddingToCart;
  final AiScanResultEntity? result;
  final List<AiScanHistoryEntryEntity> history;
  final String? errorMessage;
  final String? successMessage;

  const AiScannerState({
    this.mode = AiScanMode.imageLabeling,
    this.isScanning = false,
    this.isAddingToCart = false,
    this.result,
    this.history = const [],
    this.errorMessage,
    this.successMessage,
  });

  AiScannerState copyWith({
    AiScanMode? mode,
    bool? isScanning,
    bool? isAddingToCart,
    AiScanResultEntity? result,
    bool clearResult = false,
    List<AiScanHistoryEntryEntity>? history,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return AiScannerState(
      mode: mode ?? this.mode,
      isScanning: isScanning ?? this.isScanning,
      isAddingToCart: isAddingToCart ?? this.isAddingToCart,
      result: clearResult ? null : (result ?? this.result),
      history: history ?? this.history,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        mode,
        isScanning,
        isAddingToCart,
        result,
        history,
        errorMessage,
        successMessage,
      ];
}
