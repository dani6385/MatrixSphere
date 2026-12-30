import 'package:shared_services/shared_services.dart';

class UserChatsSync {
  const UserChatsSync._();

  static Future<void> syncLastMessage({
    required String chatId,
    required String myUid,
    required String myName,
    required String text,
    required int updatedAtMs,
    String? peerId,
    String? peerName,
    RtdbService? db,
  }) async {
    final cleanText = text.trim();
    if (chatId.trim().isEmpty || cleanText.isEmpty || myUid == 'guest_user') {
      return;
    }

    final peerUid = (peerId ?? '').trim();
    final peerTitle = (peerName ?? '').trim().isNotEmpty
        ? peerName!.trim()
        : 'Obrolan';
    final service = db ?? rtdbService;

    await service.updateData('chats/user_chats/$myUid/$chatId', <String, dynamic>{
      'peerId': peerUid,
      'peerName': peerTitle,
      'lastMessage': cleanText,
      'updatedAt': updatedAtMs,
    });

    if (peerUid.isNotEmpty) {
      await service.updateData('chats/user_chats/$peerUid/$chatId', <String, dynamic>{
        'peerId': myUid,
        'peerName': myName,
        'lastMessage': cleanText,
        'updatedAt': updatedAtMs,
      });
    }
  }
}
