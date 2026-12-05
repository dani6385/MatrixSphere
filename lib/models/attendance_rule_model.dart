import 'package:matrix_sphere/config/company_config.dart';
import 'package:matrix_sphere/config/constants/company_constants.dart';
import 'package:matrix_sphere/utils/rtdb_map_utils.dart';
//import 'package:shared_utils/shared_utils.dart';

class AttendanceRuleModel {
  final String workStart;
  final String workEnd;
  final bool isAttendanceEnabled;
  final bool requireLocation;
  final bool requirePhoto;
  final bool allowOutsideRadius;
  final int graceMinutes;
  final String photoTypeLabel;
  final double? latitude;
  final double? longitude;
  final double? radiusMeters;

  const AttendanceRuleModel({
    required this.workStart,
    required this.workEnd,
    required this.isAttendanceEnabled,
    required this.requireLocation,
    required this.requirePhoto,
    required this.allowOutsideRadius,
    required this.graceMinutes,
    required this.photoTypeLabel,
    this.latitude,
    this.longitude,
    this.radiusMeters,
  });

  factory AttendanceRuleModel.fromMap(Map<dynamic, dynamic>? rawData) {
    return AttendanceRuleModel(
      workStart: rawData?['matrixSphereWorkStart']?.toString() ??
          CompanyConstants.defaultWorkStart,
      workEnd: rawData?['matrixSphereWorkEnd']?.toString() ??
          CompanyConstants.defaultWorkEnd,
      isAttendanceEnabled: RtdbMapUtils.parseBool(
        rawData?['isAttendanceEnabled'],
        fallback: true,
      ),
      requireLocation: RtdbMapUtils.parseBool(
        rawData?['requireLocationAttendance'],
        fallback: true,
      ),
      requirePhoto: RtdbMapUtils.parseBool(
        rawData?['requirePhotoAttendance'],
        fallback: true,
      ),
      allowOutsideRadius: RtdbMapUtils.parseBool(
        rawData?['allowOutsideRadius'],
        fallback: false,
      ),
      graceMinutes: RtdbMapUtils.parseInt(
        rawData?['graceMinutes'],
        fallback: CompanyConstants.defaultGraceMinutes,
      ),
      photoTypeLabel: RtdbMapUtils.formatPhotoType(
        rawData?['photoType']?.toString(),
      ),
      latitude: RtdbMapUtils.parseDouble(
        rawData?['latitude'] ?? rawData?['lat'],
      ),
      longitude: RtdbMapUtils.parseDouble(
        rawData?['longitude'] ?? rawData?['lng'],
      ),
      radiusMeters: RtdbMapUtils.parseDouble(
        rawData?['radiusMeters'] ??
            rawData?['radius_meters'] ??
            rawData?['radius'] ??
            rawData?['attendanceRadius'],
      ),
    );
  }

  bool get hasLocationConfig => latitude != null && longitude != null;

  String get coordinateText => hasLocationConfig
      ? '${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}'
      : CompanyConfig.unconfiguredText;

  String get radiusText => (radiusMeters != null && radiusMeters! > 0)
      ? '${radiusMeters!.round()} meter'
      : '${CompanyConfig.unconfiguredText} (default ${CompanyConstants.defaultRadiusMeters.round()} meter)';
}
