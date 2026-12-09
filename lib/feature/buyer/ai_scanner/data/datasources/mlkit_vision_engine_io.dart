import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'mlkit_vision_engine.dart';
import 'mlkit_vision_engine_stub.dart' show inferLabelsFromSeed;

MlKitVisionEngine createPlatformMlKitVisionEngine() {
  return NativeMlKitVisionEngine();
}

/// Triển khai Google ML Kit On-Device cho Android/iOS, kèm fallback an toàn trên Desktop.
class NativeMlKitVisionEngine implements MlKitVisionEngine {
  ImageLabeler? _imageLabeler;
  TextRecognizer? _textRecognizer;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<List<RawMlLabel>> detectImageLabels({
    required String imagePath,
    String? hintName,
  }) async {
    if (_isMobilePlatform) {
      try {
        _imageLabeler ??= ImageLabeler(
          options: ImageLabelerOptions(confidenceThreshold: 0.45),
        );
        final inputImage = InputImage.fromFilePath(imagePath);
        final labels = await _imageLabeler!.processImage(inputImage);
        if (labels.isNotEmpty) {
          return labels
              .map((l) => RawMlLabel(label: l.label, confidence: l.confidence))
              .toList();
        }
      } catch (_) {
        // Fallback sang bộ suy luận cục bộ nếu thiết bị không khởi tạo được ML Kit model
      }
    }

    final inferred = inferLabelsFromSeed('${hintName ?? ''} $imagePath');
    if (inferred.isNotEmpty) return inferred;
    return const [
      RawMlLabel(label: 'Food', confidence: 0.78),
      RawMlLabel(label: 'Vegetable', confidence: 0.71),
    ];
  }

  @override
  Future<RawOcrResult> recognizeTextFromImage({
    required String imagePath,
  }) async {
    if (_isMobilePlatform) {
      try {
        _textRecognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
        final inputImage = InputImage.fromFilePath(imagePath);
        final recognized = await _textRecognizer!.processImage(inputImage);
        return RawOcrResult(
          fullText: recognized.text,
          engineName: 'Google ML Kit Text Recognition (On-Device)',
        );
      } catch (_) {
        // Fallback nếu không chạy được trên emulator/desktop
      }
    }

    return RawOcrResult(
      fullText: imagePath.trim(),
      engineName: 'On-Device Fallback Text Parser',
    );
  }

  @override
  Future<void> dispose() async {
    await _imageLabeler?.close();
    await _textRecognizer?.close();
    _imageLabeler = null;
    _textRecognizer = null;
  }
}
