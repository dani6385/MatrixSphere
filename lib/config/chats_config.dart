// lib/config/chats_config.dart
class ChatsConfig {
  static const String membersPath = 'members';
  static const String projectsPath = 'projects';
  static const String directChatsPath = 'chats/direct';
  static const String projectChatsPath = 'chats/projects';

  static const List<String> memberGroups = <String>[
    'matrix_member',
    'seller_sphere',
    'shop_sphere',
    'admin_mikrotik',
    'client_connect',
  ];

  static String directThreadId(String uidA, String uidB) {
    final List<String> sorted = <String>[uidA, uidB]..sort();
    return '${sorted.first}_${sorted.last}';
  }

  static String directMessagesPath(String uidA, String uidB) =>
      '$directChatsPath/${directThreadId(uidA, uidB)}/messages';

  static String projectMessagesPath(String projectId) =>
      '$projectChatsPath/$projectId/messages';
}