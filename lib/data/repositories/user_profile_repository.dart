// lib/data/repositories/user_profile_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:matrix_sphere/features/profile/edit_profile.dart';
import '../../core/constants/profile_constants.dart';
import '../../models/user_profile_model.dart';
import '../../services/profile_rtdb_service.dart';
import '../../utils/map_reader_utils.dart';
import '../../utils/tenure_calculator.dart';

class UserProfileRepository {
  final ProfileRtdbService _service;

  UserProfileRepository(this._service);

  Stream<UserProfileModel> streamProfile(String uid) {
    final User? currentUser = _service.currentUser;

    return _service.watchMember(uid).map((DatabaseEvent event) {
      final Map<dynamic, dynamic> memberData = MapReaderUtils.extractMap(event);
      final Map<String, dynamic> attendanceSummary =
          MapReaderUtils.extractSubMap(memberData, 'attendance_summary');
      final int onTimeCount = MapReaderUtils.readInt(
        attendanceSummary,
        'onTimeCount',
        fallback: 0,
      );
      final int lateCount = MapReaderUtils.readInt(
        attendanceSummary,
        'lateCount',
        fallback: 0,
      );
      final int totalAttendanceCount = MapReaderUtils.readInt(
        attendanceSummary,
        'totalAttendanceCount',
        fallback: onTimeCount + lateCount,
      );
      final String rawStartDate = MapReaderUtils.readString(
        memberData,
        'startDate',
        '',
      );
      final DateTime? parsedStartDate = parseIsoDate(rawStartDate);
      final String startDateDisplay = parsedStartDate != null
          ? '${formatIndonesianDate(parsedStartDate)} (${TenureCalculator.calculate(parsedStartDate)})'
          : ProfileConstants.notSetLabel;

      return UserProfileModel(
        uid: uid,
        displayName: MapReaderUtils.readString(
          memberData,
          'name',
          (currentUser?.displayName?.trim().isNotEmpty == true)
              ? currentUser!.displayName!.trim()
              : ProfileConstants.defaultDisplayName,
        ),
        employeeId: MapReaderUtils.readString(
          memberData,
          'employeeId',
          ProfileConstants.notSetLabel,
        ),
        department: MapReaderUtils.readString(
          memberData,
          'department',
          ProfileConstants.notSetLabel,
        ),
        role: MapReaderUtils.readString(
          memberData,
          'role',
          ProfileConstants.defaultRole,
        ),
        employmentStatus: MapReaderUtils.readString(
          memberData,
          'employmentStatus',
          ProfileConstants.notSetLabel,
        ),
        email: MapReaderUtils.readString(
          memberData,
          'email',
          (currentUser?.email?.trim().isNotEmpty == true)
              ? currentUser!.email!.trim()
              : ProfileConstants.notSetLabel,
        ),
        phone: MapReaderUtils.readString(
          memberData,
          'phone',
          ProfileConstants.notSetLabel,
        ),
        address: MapReaderUtils.readString(
          memberData,
          'address',
          ProfileConstants.notSetLabel,
        ),
        photoUrl: MapReaderUtils.readString(
          memberData,
          'photoUrl',
          currentUser?.photoURL?.trim() ?? '',
        ),
        bannerUrl: MapReaderUtils.readString(memberData, 'bannerUrl', ''),
        startDate: parsedStartDate,
        startDateDisplay: startDateDisplay,
        points: MapReaderUtils.readInt(memberData, 'points', fallback: 0),
        onTimeCount: MapReaderUtils.readInt(
          attendanceSummary,
          'onTimeCount',
          fallback: 0,
        ),
        attendanceSummary: attendanceSummary,
        totalAttendanceCount: totalAttendanceCount,
        lateCount: lateCount,
      );
    });
  }
}
