class ChatsConfig {
  static const String membersPath = 'members/matrix_member';
  static const String projectsPath = 'projects';
  static const String directChatsPath = 'chats/direct';
  static const String projectChatsPath = 'chats/projects';

  static String directThreadId(String uidA, String uidB) {
    final List<String> sorted = <String>[uidA, uidB]..sort();
    return '${sorted.first}_${sorted.last}';
  }

  static String directMessagesPath(String uidA, String uidB) =>
      '$directChatsPath/${directThreadId(uidA, uidB)}/messages';

  static String projectMessagesPath(String projectId) =>
      '$projectChatsPath/$projectId/messages';
}