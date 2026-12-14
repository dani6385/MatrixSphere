// packages/shared_services/lib/utils/widgets/telemetry_download_io.dart
import 'dart:io';

import 'package:path_provider/path_provider.dart';

String _sanitizeFileName(String rawName) {
  final cleaned = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  return cleaned.isEmpty ? 'telemetry_report.txt' : cleaned;
}

Future<String> saveTelemetryFileImpl({
  required String fileName,
  required String content,
}) async {
  final safeName = _sanitizeFileName(fileName);

  try {
    Directory? targetDir;

    if (Platform.isAndroid) {
      // Coba folder Download publik jika tersedia & bisa ditulis,
      // lalu fallback ke external storage / documents milik aplikasi.
      final publicDownloadDir = Directory('/storage/emulated/0/Download');
      if (await publicDownloadDir.exists()) {
        targetDir = publicDownloadDir;
      } else {
        targetDir = await getExternalStorageDirectory() ??
            await getApplicationDocumentsDirectory();
      }
    } else if (Platform.isIOS) {
      targetDir = await getApplicationDocumentsDirectory();
    } else {
      targetDir = await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
    }

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final file = File('${targetDir.path}/$safeName');
    await file.writeAsString(content, flush: true);

    return 'Berhasil menyimpan ke: ${file.path}';
  } on FileSystemException catch (e) {
    // Jika /storage/emulated/0/Download ditolak oleh Scoped Storage Android,
    // simpan ke direktori internal/eksternal khusus aplikasi sebagai fallback.
    if (Platform.isAndroid) {
      final fallbackDir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      if (!await fallbackDir.exists()) {
        await fallbackDir.create(recursive: true);
      }
      final fallbackFile = File('${fallbackDir.path}/$safeName');
      await fallbackFile.writeAsString(content, flush: true);
      return 'Tersimpan di penyimpanan aplikasi: ${fallbackFile.path}';
    }
    throw Exception('Gagal menulis file storage: ${e.message}');
  }
}