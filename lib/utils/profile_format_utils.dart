import 'package:matrix_sphere/config/profile_config.dart';

class ProfileFormatUtils {
  ProfileFormatUtils._();

  static String pickString(List<dynamic> sources, {String fallback = ''}) {
    for (final item in sources) {
      final value = item?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return fallback;
  }

  static String displayOrDash(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? ProfileConfig.emptyPlaceholder : trimmed;
  }

  static List<String> activeRoleFlags(Map<String, bool> roles) {
    return roles.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();
  }
}