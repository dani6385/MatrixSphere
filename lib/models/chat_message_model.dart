// lib/models/chat_message_model.dart
class ChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final int timestampMs;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestampMs,
  });

  factory ChatMessageModel.fromMap(String id, Map<dynamic, dynamic> map) {
    final Object? rawTs = map['timestamp'];
    int parsedTs = 0;
    if (rawTs is int) {
      parsedTs = rawTs;
    } else if (rawTs is num) {
      parsedTs = rawTs.toInt();
    } else if (rawTs != null) {
      parsedTs = int.tryParse(rawTs.toString()) ?? 0;
    }

    return ChatMessageModel(
      id: id,
      senderId: map['senderId']?.toString() ?? '',
      senderName: map['senderName']?.toString().trim().isNotEmpty == true
          ? map['senderName'].toString().trim()
          : 'Anggota',
      text: map['text']?.toString() ?? '',
      timestampMs: parsedTs,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': timestampMs,
    };
  }
}