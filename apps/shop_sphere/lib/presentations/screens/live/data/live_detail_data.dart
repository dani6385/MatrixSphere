import 'package:flutter/foundation.dart';

/// Model pesan percakapan real-time pada ruang siaran langsung (live view).
@immutable
class LiveChatMessage {
  const LiveChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.text,
    required this.createdAtMs,
    this.senderRole = 'buyer',
    this.senderPhotoUrl,
    this.isSeller = false,
  });

  final String id;
  final String senderUid;
  final String senderName;
  final String text;
  final int createdAtMs;
  final String senderRole;
  final String? senderPhotoUrl;
  final bool isSeller;

  factory LiveChatMessage.fromMap(Map<dynamic, dynamic> map, String key) {
    String readStr(Object? raw, [String fallback = '']) {
      final text = raw?.toString().trim() ?? '';
      return text.isEmpty ? fallback : text;
    }

    int parseInt(Object? raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return int.tryParse('$raw') ??
          DateTime.tryParse('$raw')?.millisecondsSinceEpoch ??
          0;
    }

    final role = readStr(map['senderRole'], 'buyer').toLowerCase();
    final photo = readStr(map['senderPhotoUrl']);

    return LiveChatMessage(
      id: key,
      senderUid: readStr(map['senderUid'] ?? map['senderId']),
      senderName: readStr(map['senderName'], 'Pembeli'),
      text: readStr(map['text'] ?? map['message']),
      createdAtMs: parseInt(map['createdAt'] ?? map['timestamp']),
      senderRole: role,
      senderPhotoUrl: photo.isEmpty ? null : photo,
      isSeller:
          map['isSeller'] == true || role == 'seller' || role == 'host',
    );
  }

  Map<String, Object?> toRtdbMap() {
    return <String, Object?>{
      'senderUid': senderUid,
      'senderName': senderName,
      'senderRole': senderRole,
      if (senderPhotoUrl != null && senderPhotoUrl!.trim().isNotEmpty)
        'senderPhotoUrl': senderPhotoUrl!.trim(),
      'isSeller': isSeller,
      'text': text,
      'createdAt': createdAtMs,
    };
  }
}

class LiveDetailData {
  const LiveDetailData._();

  static const int maxMessageLength = 300;
  static const int messageHistoryLimit = 100;

  static const List<String> quickMessages = <String>[
    'Halo kak!',
    'Ready stok?',
    'Berapa harganya?',
    'Ada promo / diskon?',
    'Bisa jemput hari ini?',
  ];

  /// Path RTDB percakapan live sesuai konvensi root `chats/`.
  static String messagesPath(String streamId) =>
      'chats/live_rooms/$streamId/messages';

  static String formatTime(int millis) {
    if (millis <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatViewerCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }
}
