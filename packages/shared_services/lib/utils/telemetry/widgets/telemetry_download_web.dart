// packages/shared_services/lib/utils/widgets/telemetry_download_web.dart
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<String> saveTelemetryFileImpl({
  required String fileName,
  required String content,
}) async {
  final bytes = utf8.encode(content);
  final blob = web.Blob(
    <JSUint8Array>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'text/plain;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);

  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';

  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);

  return 'Berhasil mengunduh $fileName';
}