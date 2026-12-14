// packages/shared_services/lib/utils/widgets/telemetry_download_io.dart
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

String _sanitizeFileName(String rawName) {
  final cleaned = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  return cleaned.isEmpty ? 'telemetry_report.txt' : cleaned;
}

Future<Directory> _resolveTargetDirectory() async {
  Directory? targetDir;

  if (Platform.isAndroid) {
    targetDir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
  } else if (Platform.isIOS) {
    targetDir = await getApplicationDocumentsDirectory();
  } else {
    targetDir = await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
  }

  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }

  return targetDir;
}

Future<String> saveTelemetryFileImpl({
  required String fileName,
  required String content,
}) async {
  final safeName = _sanitizeFileName(fileName);
  final targetDir = await _resolveTargetDirectory();
  final file = File('${targetDir.path}/$safeName');

  await file.writeAsString(content, flush: true);

  if (Platform.isAndroid || Platform.isIOS) {
    final xFile = XFile(
      file.path,
      mimeType: 'text/plain',
      name: safeName,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [xFile],
        subject: safeName,
        text: 'Laporan telemetri: $safeName',
      ),
    );
  }

  return 'Berhasil menyimpan & membagikan: ${file.path}';
}
