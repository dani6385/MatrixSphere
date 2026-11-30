// lib/config/profile_config.dart
class ProfileConfig {
  static const String membersPath = 'members';
  //static const String memberPathPrefix = 'members/matrix_member';

  static String memberPath(String uid, {String group = 'matrix_member'}) {
    return '$membersPath/$group/$uid';
  }
}
