// lib/config/profile_config.dart
class ProfileConfig {
  static const String membersPath = 'members';
  static const String matrixMemberGroup = 'matrix_member';
  static const String matrixMemberBasePath = '$membersPath/$matrixMemberGroup';

  static const List<String> employmentStatusOptions = <String>[
    'Karyawan Tetap',
    'Karyawan Kontrak (PKWT)',
    'Pekerja Harian / Lepas',
    'Magang / PKL',
  ];

  static String memberPath(String uid, {String group = 'matrix_member'}) {
    return '$membersPath/$group/$uid';
  }
}
