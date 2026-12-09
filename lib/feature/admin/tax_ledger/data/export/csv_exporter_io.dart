import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'csv_exporter.dart';

Future<CsvExportResult> exportCsvReport({
  required String filename,
  required String csvContent,
}) async {
  final filePath = p.join(Directory.systemTemp.path, filename);
  final file = File(filePath);
  await file.writeAsBytes(utf8.encode(csvContent), flush: true);

  bool copied = false;
  try {
    await Clipboard.setData(ClipboardData(text: csvContent));
    copied = true;
  } catch (_) {}

  return CsvExportResult(
    savedFilePath: filePath,
    copiedToClipboard: copied,
    csvContent: csvContent,
  );
}
