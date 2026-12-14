// packages/shared_services/lib/utils/widgets/telemetry_download_io.dart
import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> saveTelemetryFileImpl({
  required String fileName,
  required String content,
}) async {
  Directory? targetDir;

  if (Platform.isAndroid) {
    final extDir = await getExternalStorageDirectory();
    targetDir = extDir ?? await getApplicationDocumentsDirectory();
  } else if (Platform.isIOS) {
    targetDir = await getApplicationDocumentsDirectory();
  } else {
    targetDir = await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
  }

  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }

  final file = File('${targetDir.path}/$fileName');
  await file.writeAsString(content, flush: true);

  return 'Berhasil menyimpan ke: ${file.path}';
}