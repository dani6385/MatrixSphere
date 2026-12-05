// lib/models/chat_target_model.dart
enum ChatTargetType {
  member,
  project,
}

class ChatTargetModel {
  final String id;
  final String title;
  final String subtitle;
  final ChatTargetType type;

  const ChatTargetModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
  });

  bool get isProject => type == ChatTargetType.project;
}

