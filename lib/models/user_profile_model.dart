// lib/models/user_profile_model.dart
class UserProfileModel {
  final String uid;
  final String displayName;
  final String employeeId;
  final String department;
  final String role;
  final String employmentStatus;
  final String email;
  final String phone;
  final String address;
  final String photoUrl;
  final String bannerUrl;
  final DateTime? startDate;
  final String startDateDisplay;
  final int points;
  final int totalAttendanceCount;
  final int onTimeCount;
  final int lateCount;
  final Map<String, dynamic> attendanceSummary;

  const UserProfileModel({
    required this.uid,
    required this.displayName,
    required this.employeeId,
    required this.department,
    required this.role,
    required this.employmentStatus,
    required this.email,
    required this.phone,
    required this.address,
    required this.photoUrl,
    required this.bannerUrl,
    required this.startDate,
    required this.startDateDisplay,
    required this.points,
    required this.totalAttendanceCount,
    required this.onTimeCount,
    required this.lateCount,
    required this.attendanceSummary,
  });
}