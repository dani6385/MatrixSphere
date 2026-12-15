// packages/shared_services/lib/utils/telemetry_download_helper.dart
import 'widgets/telemetry_download_stub.dart'
    if (dart.library.js_interop) 'widgets/telemetry_download_web.dart'
    if (dart.library.io) 'widgets/telemetry_download_io.dart';

Future<String> downloadTelemetryFile({
  required String fileName,
  required String content,
}) {
  return saveTelemetryFileImpl(fileName: fileName, content: content);
}
