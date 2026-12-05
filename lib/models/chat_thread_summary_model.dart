import 'chat_target_model.dart';

class ChatThreadSummaryModel {
  final ChatTargetModel target;
  final String displayName;
  final String lastMessage;
  final int lastTimestampMs;

  const ChatThreadSummaryModel({
    required this.target,
    required this.displayName,
    required this.lastMessage,
    required this.lastTimestampMs,
  });
}