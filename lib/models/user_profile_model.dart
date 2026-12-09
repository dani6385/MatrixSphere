class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String photoUrl;
  final String bannerUrl;
  final String role;
  final String department;
  final String employeeId;
  final String employmentStatus;
  final String startDate;
  final bool isActive;
  final bool isVerifiedByMatrix;
  final String verificationStatus;
  final String verifiedAt;
  final String verifiedBy;
  final Map<String, bool> roles;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.photoUrl,
    required this.bannerUrl,
    required this.role,
    required this.department,
    required this.employeeId,
    required this.employmentStatus,
    required this.startDate,
    required this.isActive,
    required this.isVerifiedByMatrix,
    required this.verificationStatus,
    required this.verifiedAt,
    required this.verifiedBy,
    required this.roles,
  });

  bool get isMatrixMember => roles['isMatrixMember'] == true;
  bool get isAdmin => roles['isAdmin'] == true;

  factory UserProfile.fromMap(String uid, Map<dynamic, dynamic> map) {
    String readStr(List<dynamic> keys, {String fallback = ''}) {
      for (final k in keys) {
        final v = map[k]?.toString().trim() ?? '';
        if (v.isNotEmpty) return v;
      }
      return fallback;
    }

    final parsedRoles = <String, bool>{};
    final rawRoles = map['roles'];
    if (rawRoles is Map) {
      rawRoles.forEach((key, val) {
        if (key != null) parsedRoles[key.toString()] = val == true;
      });
    }

    return UserProfile(
      uid: readStr(['uid'], fallback: uid),
      name: readStr(['name'], fallback: 'Pengguna'),
      email: readStr(['email']),
      phone: readStr(['phone']),
      address: readStr(['address']),
      photoUrl: readStr(['photoUrl']),
      bannerUrl: readStr(['bannerUrl']),
      role: readStr(['role'], fallback: 'Anggota'),
      department: readStr(['department']),
      employeeId: readStr(['employeeId']),
      employmentStatus: readStr(['employmentStatus']),
      startDate: readStr(['startDate']),
      isActive: map['isActive'] != false,
      isVerifiedByMatrix: map['isVerifiedByMatrix'] == true,
      verificationStatus: readStr(['verificationStatus'], fallback: '-'),
      verifiedAt: readStr(['verifiedAt'], fallback: '-'),
      verifiedBy: readStr(['verifiedBy'], fallback: '-'),
      roles: parsedRoles,
    );
  }
}