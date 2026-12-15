import 'dart:io';

import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class AttendanceSubmissionResult {
  final bool success;
  final String message;
  final Map<String, Object?>? record;

  const AttendanceSubmissionResult({
    required this.success,
    required this.message,
    this.record,
  });
}

class AttendanceSubmissionService {
  final RtdbService _rtdbService;
  final AnalyticsService _analyticsService;
  final AppTelemetryService _telemetry;
  final ImgbbService? _imgbbService;

  AttendanceSubmissionService({
    RtdbService? rtdbService,
    AnalyticsService? analyticsService,
    AppTelemetryService? telemetry,
    this._imgbbService,
  })  : _rtdbService = rtdbService ?? rtdbServiceInstanceFallback(),
        _analyticsService = analyticsService ?? analyticsServiceFallback(),
        _telemetry = telemetry ?? AppTelemetryService.instance;

  static RtdbService rtdbServiceInstanceFallback() => rtdbService;
  static AnalyticsService analyticsServiceFallback() => analyticsService;

  Future<AttendanceSubmissionResult> submitAttendance({
    required MatrixAppSource appSource,
    required String screenName,
    String? shopId,
    String? employeeId,
    String? employeeName,
    CameraController? cameraController,
    bool isCameraInitialized = false,
    bool isInRange = false,
    double distanceToOffice = 0.0,
    double? latitude,
    double? longitude,
    Future<void> Function(Map<String, Object?> record)? onSubmitted,
  }) async {
    final cleanShopId = (shopId ?? '').trim();
    final scopeKey = cleanShopId.isNotEmpty ? 'shop_$cleanShopId' : 'matrix';
    final resolvedUid = (employeeId ?? '').trim().isNotEmpty
        ? employeeId!.trim()
        : (FirebaseAuth.instance.currentUser?.uid ?? '').trim();

    if (resolvedUid.isEmpty) {
      const msg = 'ID karyawan / user tidak ditemukan. Silakan login ulang.';
      await _telemetry.recordLog(
        app: appSource,
        level: TelemetryLogLevel.warning,
        message: msg,
        extra: {'scopeKey': scopeKey},
      );
      return const AttendanceSubmissionResult(success: false, message: msg);
    }

    try {
      String? photoUrl;
      String? localPhotoPath;

      if (isCameraInitialized &&
          cameraController != null &&
          cameraController.value.isInitialized &&
          !cameraController.value.isTakingPicture) {
        final XFile captured = await cameraController.takePicture();
        localPhotoPath = captured.path;

        if (_imgbbService != null && localPhotoPath.isNotEmpty) {
          final uploaded = await _imgbbService.uploadFile(File(localPhotoPath));
          final url = uploaded.displayUrl.isNotEmpty
              ? uploaded.displayUrl
              : uploaded.url;
          if (url.trim().isNotEmpty) {
            photoUrl = url.trim();
          }
        }
      }

      final now = DateTime.now();
      final dateKey =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final record = <String, Object?>{
        'employeeId': resolvedUid,
        if (employeeName != null && employeeName.trim().isNotEmpty)
          'employeeName': employeeName.trim(),
        'dateKey': dateKey,
        'submittedAt': now.toIso8601String(),
        'timestamp': now.millisecondsSinceEpoch,
        'isInRange': isInRange,
        'distanceToOffice': distanceToOffice,
        'latitude': ?latitude,
        'longitude': ?longitude,
        'photoUrl': ?photoUrl,
        'localPhotoPath': ?localPhotoPath,
      };

      if (onSubmitted != null) {
        await onSubmitted(record);
      } else {
        await _rtdbService.setAttendanceRecord(
          scopeKey: scopeKey,
          uid: resolvedUid,
          dateKey: dateKey,
          attendanceData: record,
          shopId: cleanShopId.isNotEmpty ? cleanShopId : null,
        );
      }

      await _analyticsService.logEvent(
        appKey: appSource.key,
        appLabel: appSource.label,
        eventName: 'attendance_submitted',
        route: screenName,
        params: <String, Object?>{
          'scope_key': scopeKey,
          'date_key': dateKey,
          'in_range': isInRange,
          'distance_m': distanceToOffice.round(),
          'has_photo': photoUrl != null || localPhotoPath != null,
        },
      );

      return AttendanceSubmissionResult(
        success: true,
        message: 'Absensi berhasil disimpan ($dateKey).',
        record: record,
      );
    } catch (e, stack) {
      await _telemetry.recordCrash(
        app: appSource,
        error: e,
        stackTrace: stack,
        reason: 'AttendanceSubmissionService.submitAttendance gagal',
        fatal: false,
        extra: <String, dynamic>{
          'scopeKey': scopeKey,
          'uid': resolvedUid,
          'isInRange': isInRange,
          'distanceToOffice': distanceToOffice,
        },
      );

      return AttendanceSubmissionResult(
        success: false,
        message: 'Gagal memproses absensi: $e',
      );
    }
  }
}