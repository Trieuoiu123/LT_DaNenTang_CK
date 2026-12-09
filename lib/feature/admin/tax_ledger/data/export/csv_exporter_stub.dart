import 'package:flutter/services.dart';
import 'csv_exporter.dart';

Future<CsvExportResult> exportCsvReport({
  required String filename,
  required String csvContent,
}) async {
  bool copied = false;
  try {
    await Clipboard.setData(ClipboardData(text: csvContent));
    copied = true;
  } catch (_) {}

  return CsvExportResult(
    savedFilePath: null,
    copiedToClipboard: copied,
    csvContent: csvContent,
  );
}
