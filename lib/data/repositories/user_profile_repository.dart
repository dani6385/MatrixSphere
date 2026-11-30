// lib/data/repositories/user_profile_repository.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
//import 'package:matrix_sphere/features/profile/edit_profile.dart';
import 'package:matrix_sphere/utils/rtdb_map_utils.dart';
import '../../core/constants/profile_constants.dart';
import '../../models/user_profile_model.dart';
import '../../services/profile_rtdb_service.dart';
import '../../utils/tenure_calculator.dart';

class UserProfileRepository {
  final ProfileRtdbService _service;

  UserProfileRepository(this._service);

  Future<Map<dynamic, dynamic>?> loadExistingMember(String uid) {
    return _service.fetchMemberMap(uid);
  }

  Future<String?> uploadMedia({required String uid, required bool isBanner}) {
    return _service.pickAndUploadImage(uid: uid, isBanner: isBanner);
  }

  Future<void> saveProfile({
    required String uid,
    required String name,
    required String phone,
    required String address,
    required String department,
    required String role,
    required String employeeId,
    required String employmentStatus,
    required String startDate,
    required String photoUrl,
    required String bannerUrl,
    String? existingEmail,
    String group = 'matrix_member',
  }) async {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final Map<String, dynamic> payload = <String, dynamic>{
      'uid': uid,
      'name': name.trim(),
      'employeeId': employeeId.trim(),
      'email': currentUser?.email ?? existingEmail ?? '',
      'phone': phone.trim(),
      'address': address.trim(),
      'department': department.trim(),
      'role': role.trim().isEmpty ? 'Staf / Karyawan' : role.trim(),
      'employmentStatus': employmentStatus.trim().isEmpty
          ? 'Karyawan Tetap'
          : employmentStatus.trim(),
      'startDate': startDate.trim(),
      'photoUrl': photoUrl.trim(),
      'bannerUrl': bannerUrl.trim(),
      'updatedAt': DateTime.now().toIso8601String(),
    };

    await _service.upsertMemberProfile(
      uid: uid,
      payload: payload,
      group: group,
    );
  }

  Stream<UserProfileModel> streamProfile(String uid) {
    final User? currentUser = _service.currentUser;

    return _service.watchMember(uid).map((DatabaseEvent event) {
      final Map<dynamic, dynamic> memberData = RtdbMapUtils.extractMap(event);
      final Map<String, dynamic> attendanceSummary = RtdbMapUtils.extractSubMap(
        memberData,
        'attendance_summary',
      );
      final int onTimeCount = RtdbMapUtils.readInt(
        attendanceSummary,
        'onTimeCount',
        fallback: 0,
      );
      final int lateCount = RtdbMapUtils.readInt(
        attendanceSummary,
        'lateCount',
        fallback: 0,
      );
      final int totalAttendanceCount = RtdbMapUtils.readInt(
        attendanceSummary,
        'totalAttendanceCount',
        fallback: onTimeCount + lateCount,
      );
      final String rawStartDate = RtdbMapUtils.readString(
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
        displayName: RtdbMapUtils.readString(
          memberData,
          'name',
          (currentUser?.displayName?.trim().isNotEmpty == true)
              ? currentUser!.displayName!.trim()
              : ProfileConstants.defaultDisplayName,
        ),
        employeeId: RtdbMapUtils.readString(
          memberData,
          'employeeId',
          ProfileConstants.notSetLabel,
        ),
        department: RtdbMapUtils.readString(
          memberData,
          'department',
          ProfileConstants.notSetLabel,
        ),
        role: RtdbMapUtils.readString(
          memberData,
          'role',
          ProfileConstants.defaultRole,
        ),
        employmentStatus: RtdbMapUtils.readString(
          memberData,
          'employmentStatus',
          ProfileConstants.notSetLabel,
        ),
        email: RtdbMapUtils.readString(
          memberData,
          'email',
          (currentUser?.email?.trim().isNotEmpty == true)
              ? currentUser!.email!.trim()
              : ProfileConstants.notSetLabel,
        ),
        phone: RtdbMapUtils.readString(
          memberData,
          'phone',
          ProfileConstants.notSetLabel,
        ),
        address: RtdbMapUtils.readString(
          memberData,
          'address',
          ProfileConstants.notSetLabel,
        ),
        photoUrl: RtdbMapUtils.readString(
          memberData,
          'photoUrl',
          currentUser?.photoURL?.trim() ?? '',
        ),
        bannerUrl: RtdbMapUtils.readString(memberData, 'bannerUrl', ''),
        startDate: parsedStartDate,
        startDateDisplay: startDateDisplay,
        points: RtdbMapUtils.readInt(memberData, 'points', fallback: 0),
        onTimeCount: RtdbMapUtils.readInt(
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

  Future<void> saveWorkerProfile({
    required String uid,
    required String name,
    required String employeeId,
    required String email,
    required String phone,
    required String department,
    required String role,
    required String employmentStatus,
    required String address,
    required DateTime startDate,
    required String photoUrl,
    required String bannerUrl,
  }) async {}

  String formatIndonesianDate(DateTime parsedStartDate) {
    const List<String> months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${parsedStartDate.day} ${months[parsedStartDate.month - 1]} ${parsedStartDate.year}';
  }
}
