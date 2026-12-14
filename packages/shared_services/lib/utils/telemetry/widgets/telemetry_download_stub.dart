// packages/shared_services/lib/utils/widgets/telemetry_download_stub.dart
Future<String> saveTelemetryFileImpl({
  required String fileName,
  required String content,
}) async {
  return 'Pengunduhan file tidak didukung di platform ini ($fileName).';
}