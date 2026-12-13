import 'dart:async';

import 'app_telemetry_service.dart';

class CrashReportRecord {
  final String id;
  final String appKey;
  final String appTitle;
  final String packageName;
  final String reason;
  final String message;
  final String? stackTrace;
  final bool fatal;
  final String? uid;
  final int createdAt;

  const CrashReportRecord({
    required this.id,
    required this.appKey,
    required this.appTitle,
    required this.packageName,
    required this.reason,
    required this.message,
    this.stackTrace,
    required this.fatal,
    this.uid,
    required this.createdAt,
  });

  DateTime get timestamp => createdAt > 0
      ? DateTime.fromMillisecondsSinceEpoch(createdAt)
      : DateTime.now();

  factory CrashReportRecord.fromTelemetry(TelemetryRecord record) {
    return CrashReportRecord(
      id: record.id,
      appKey: record.appKey,
      appTitle: record.appLabel,
      packageName: record.extra['packageName']?.toString() ?? '',
      reason: record.message,
      message: record.error ?? record.message,
      stackTrace: record.stackTrace,
      fatal: record.level == TelemetryLogLevel.fatal.name,
      uid: record.uid,
      createdAt: record.timestamp,
    );
  }
}

/// Wrapper kompatibilitas yang meneruskan seluruh laporan ke [AppTelemetryService]
/// sehingga semua crash terpusat di Firebase Crashlytics & RTDB (`telemetry/crashes`).
class CrashReportRtdbService {
  Future<void> saveReport({
    required String appKey,
    required String appTitle,
    required String packageName,
    required String reason,
    required String message,
    StackTrace? stackTrace,
    bool fatal = false,
  }) async {
    await AppTelemetryService.instance.recordCrash(
      app: MatrixAppSource.fromKey(appKey),
      error: message,
      stackTrace: stackTrace,
      reason: reason,
      fatal: fatal,
      extra: <String, dynamic>{
        'appTitle': appTitle,
        'packageName': packageName,
      },
    );
  }

  Stream<List<CrashReportRecord>> watchReportsByApp(
    String appKey, {
    int limit = 50,
  }) {
    return AppTelemetryService.instance
        .watchCrashes(
          filterApp: MatrixAppSource.fromKey(appKey),
          limit: limit,
        )
        .map((list) => list.map(CrashReportRecord.fromTelemetry).toList());
  }

  Stream<List<CrashReportRecord>> watchReportsForApps(
    List<String> appKeys, {
    int limitPerApp = 30,
  }) {
    return AppTelemetryService.instance
        .watchCrashes(limit: limitPerApp * appKeys.length)
        .map(
          (list) => list
              .where((item) => appKeys.contains(item.appKey))
              .map(CrashReportRecord.fromTelemetry)
              .toList(),
        );
  }

  Future<void> clearReportsForApp(String appKey) async {
    await AppTelemetryService.instance.clearRecords(
      filterApp: MatrixAppSource.fromKey(appKey),
      isLog: false,
    );
  }
}

final crashReportRtdbService = CrashReportRtdbService();
