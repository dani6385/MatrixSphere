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
  final ImgbbService? _imgbbService;

  AttendanceSubmissionService({RtdbService? rtdbService, this._imgbbService});

  static RtdbService rtdbServiceInstanceFallback() => rtdbService;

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
    (shopId ?? '').trim();
    final resolvedUid = (employeeId ?? '').trim().isNotEmpty
        ? employeeId!.trim()
        : (FirebaseAuth.instance.currentUser?.uid ?? '').trim();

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

    return AttendanceSubmissionResult(
      success: true,
      message: 'Absensi berhasil disimpan ($dateKey).',
      record: record,
    );
  }
}
