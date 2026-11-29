// lib/config/profile_config.dart
class ProfileConfig {
  static const String memberPathPrefix = 'members/matrix_member';

  static String memberPath(String uid) => '$memberPathPrefix/$uid';
}
