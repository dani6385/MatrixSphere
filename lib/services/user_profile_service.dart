import 'package:firebase_database/firebase_database.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';

class UserProfileService {
  final FirebaseDatabase _database;

  UserProfileService({FirebaseDatabase? database})
      : _database = database ?? FirebaseDatabase.instance;

  Future<UserProfile?> fetchProfile(String uid) async {
    final snap = await _database.ref('users/$uid').get();
    if (!snap.exists || snap.value is! Map) return null;
    final map = Map<dynamic, dynamic>.from(snap.value as Map);
    return UserProfile.fromMap(uid, map);
  }

  /// Hanya memperbarui field keperluan perusahaan di `matrix_sphere`.
  /// Data pribadi (name, phone, address, photoUrl, bannerUrl, email) tidak diubah.
  Future<void> updateCompanyFields({
    required String uid,
    required String department,
    required String employeeId,
    required String employmentStatus,
    required String role,
    required String startDate,
    required bool isActive,
    required bool isVerifiedByMatrix,
    required String verificationStatus,
    required bool isMatrixMember,
    required bool isAdmin,
    String? verifiedByUid,
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    final updates = <String, dynamic>{
      'department': department.trim(),
      'employeeId': employeeId.trim(),
      'employmentStatus': employmentStatus.trim(),
      'role': role.trim(),
      'startDate': startDate.trim(),
      'isActive': isActive,
      'isVerifiedByMatrix': isVerifiedByMatrix,
      'verificationStatus': verificationStatus.trim().isEmpty
          ? (isVerifiedByMatrix ? 'verified' : 'unverified')
          : verificationStatus.trim(),
      'roles/isMatrixMember': isMatrixMember,
      'roles/isAdmin': isAdmin,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };

    if (isVerifiedByMatrix) {
      updates['verifiedAt'] = nowIso;
      if (verifiedByUid != null && verifiedByUid.trim().isNotEmpty) {
        updates['verifiedBy'] = verifiedByUid.trim();
      }
    }

    await _database.ref('users/$uid').update(updates);
  }
}