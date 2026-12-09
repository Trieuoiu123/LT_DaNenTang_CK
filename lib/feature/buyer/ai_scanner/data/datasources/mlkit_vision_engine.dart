import 'mlkit_vision_engine_stub.dart'
    if (dart.library.io) 'mlkit_vision_engine_io.dart' as platform_engine;

class RawMlLabel {
  final String label;
  final double confidence;

  const RawMlLabel({
    required this.label,
    required this.confidence,
  });
}

class RawOcrResult {
  final String fullText;
  final String engineName;

  const RawOcrResult({
    required this.fullText,
    required this.engineName,
  });
}

/// Giao diện engine thị giác máy tính on-device (Google ML Kit / Web fallback).
abstract interface class MlKitVisionEngine {
  Future<List<RawMlLabel>> detectImageLabels({
    required String imagePath,
    String? hintName,
  });

  Future<RawOcrResult> recognizeTextFromImage({
    required String imagePath,
  });

  Future<void> dispose();
}

MlKitVisionEngine createDefaultMlKitVisionEngine() {
  return platform_engine.createPlatformMlKitVisionEngine();
}
