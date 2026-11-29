// lib/form/edit_profile_form_args.dart

import 'package:matrix_sphere/features/profile/core/constants/profile_constants.dart';
import 'package:matrix_sphere/features/profile/models/user_profile_model.dart';

class EditProfileFormArgs {
  final String uid;
  final String initialName;
  final String initialEmployeeId;
  final String initialEmail;
  final String initialPhone;
  final String initialDepartment;
  final String initialRole;
  final String initialEmploymentStatus;
  final String initialAddress;
  final DateTime? initialStartDate;
  final String initialPhotoUrl;
  final String initialBannerUrl;

  const EditProfileFormArgs({
    required this.uid,
    required this.initialName,
    required this.initialEmployeeId,
    required this.initialEmail,
    required this.initialPhone,
    required this.initialDepartment,
    required this.initialRole,
    required this.initialEmploymentStatus,
    required this.initialAddress,
    required this.initialStartDate,
    required this.initialPhotoUrl,
    required this.initialBannerUrl,
  });

  static String _cleanFallback(String value) =>
      value == ProfileConstants.notSetLabel ? '' : value;

  factory EditProfileFormArgs.fromProfile(UserProfileModel profile) {
    return EditProfileFormArgs(
      uid: profile.uid,
      initialName: profile.displayName,
      initialEmployeeId: _cleanFallback(profile.employeeId),
      initialEmail: _cleanFallback(profile.email),
      initialPhone: _cleanFallback(profile.phone),
      initialDepartment: _cleanFallback(profile.department),
      initialRole: profile.role,
      initialEmploymentStatus: profile.employmentStatus,
      initialAddress: _cleanFallback(profile.address),
      initialStartDate: profile.startDate,
      initialPhotoUrl: profile.photoUrl,
      initialBannerUrl: profile.bannerUrl,
    );
  }
}
