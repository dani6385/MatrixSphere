class ProfileConfig {
  ProfileConfig._();

  static const String usersPath = 'users';
  static String userDocPath(String uid) => '$usersPath/$uid';

  static const String defaultUserName = 'Pengguna';
  static const String defaultRole = 'Anggota';
  static const String emptyPlaceholder = '-';
}