class ChatsConfig {
  static const String membersPath = 'members';
  static const String directChatsPath = 'chats/direct';

  static const List<String> memberGroups = <String>[
    'matrix_sphere',
    'seller_sphere',
    'shop_sphere',
    'admin_mikrotik',
    'client_connect',
  ];

  static String memberGroupPath(String group) => '$membersPath/$group';

  static String memberUidPath(String group, String uid) =>
      '$membersPath/$group/$uid';

  static String directThreadId(String uidA, String uidB) {
    final List<String> sorted = <String>[uidA, uidB]..sort();
    return '${sorted.first}_${sorted.last}';
  }

  static String directMessagesPath(String uidA, String uidB) =>
      '$directChatsPath/${directThreadId(uidA, uidB)}/messages';
}