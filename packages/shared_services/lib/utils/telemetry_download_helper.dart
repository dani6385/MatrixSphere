import 'telmetry/telemetry_download_stub.dart'
    if (dart.library.js_interop) 'telemetry_download_web.dart'
    if (dart.library.io) 'telemetry_download_io.dart';

Future<String> downloadTelemetryFile({
  required String fileName,
  required String content,
}) {
  return saveTelemetryFileImpl(fileName: fileName, content: content);
}