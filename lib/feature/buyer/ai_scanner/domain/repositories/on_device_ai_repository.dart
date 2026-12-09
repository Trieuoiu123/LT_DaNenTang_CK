import '../entities/ai_scan_result_entity.dart';

/// Repository trừu tượng cho tính năng On-Device AI (ML Kit Image Labeling & OCR).
abstract interface class OnDeviceAiRepository {
  Future<AiScanResultEntity> analyzeIngredientImage({
    required String imagePath,
    String? hintName,
  });

  Future<AiScanResultEntity> scanShoppingListImage({
    required String imagePath,
  });

  Future<AiScanResultEntity> parseShoppingListText({
    required String rawText,
  });

  Future<List<AiScanHistoryEntryEntity>> getScanHistory();

  Future<void> clearScanHistory();
}
