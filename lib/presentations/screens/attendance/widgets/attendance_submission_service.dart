import 'package:camera/camera.dart';
import '../data/attendance_data.dart';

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
  Future<AttendanceSubmissionResult> submitAttendance({
    String appSource = 'matrixsphere',
    String screenName = 'attendance_screen',
    String shopId = AttendanceHardcodeData.defaultShopId,
    String employeeId = AttendanceHardcodeData.defaultEmployeeId,
    String employeeName = AttendanceHardcodeData.defaultEmployeeName,
    CameraController? cameraController,
    bool isCameraInitialized = false,
    bool isInRange = true,
    double distanceToOffice = AttendanceHardcodeData.defaultDistanceToOffice,
    double? latitude = AttendanceHardcodeData.defaultLatitude,
    double? longitude = AttendanceHardcodeData.defaultLongitude,
    Future<void> Function(Map<String, Object?> record)? onSubmitted,
  }) async {
    String? localPhotoPath;

    if (isCameraInitialized &&
        cameraController != null &&
        cameraController.value.isInitialized &&
        !cameraController.value.isTakingPicture) {
      final XFile captured = await cameraController.takePicture();
      localPhotoPath = captured.path;
    } else {
      localPhotoPath = 'hardcode_selfie.jpg';
    }

    final now = DateTime.now();
    final dateKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final record = <String, Object?>{
      'appSource': appSource,
      'screenName': screenName,
      'shopId': shopId,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'dateKey': dateKey,
      'submittedAt': now.toIso8601String(),
      'timestamp': now.millisecondsSinceEpoch,
      'isInRange': isInRange,
      'distanceToOffice': distanceToOffice,
      'latitude': latitude,
      'longitude': longitude,
      'photoUrl': 'https://example.invalid/hardcode-attendance.jpg',
      'localPhotoPath': localPhotoPath,
    };

    await onSubmitted?.call(record);

    return AttendanceSubmissionResult(
      success: true,
      message: 'Absensi hardcode berhasil disimpan ($dateKey).',
      record: record,
    );
  }
}
