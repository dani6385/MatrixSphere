// matrixsphere/packages/shared_services/widgets/crash_reports.dart
import 'package:shared_services/firebase/crash_report_rtdb_service.dart';
import 'package:shared_services/firebase/crashlytics_service.dart';

Future<void> reportAppError({
  required CrashlyticsService crashlytics,
  required CrashReportRtdbService rtdb,
  required String appKey,
  required String appTitle,
  required String packageName,
  required Object error,
  StackTrace? stackTrace,
  required String reason,
  bool fatal = false,
  Iterable<Object> information = const [],
}) async {
  final effectiveStack = stackTrace ?? StackTrace.current;
  await crashlytics.setCustomKey('app_name', appKey);
  await crashlytics.log('[$appKey] $reason: $error');
  await crashlytics.recordError(
    error,
    effectiveStack,
    reason: reason,
    fatal: fatal,
    information: information,
  );

  await rtdb.saveReport(
    appKey: appKey,
    appTitle: appTitle,
    packageName: packageName,
    reason: reason,
    message: error.toString(),
    stackTrace: effectiveStack,
    fatal: fatal,
  );
}