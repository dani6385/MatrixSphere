import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:matrix_sphere/config/chats_config.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

class ChatsRtdbService {
  User? get currentUser => FirebaseAuth.instance.currentUser;

  String get currentUid => currentUser?.uid ?? rtdbService.currentUid ?? '';

  String get currentSenderName {
    final String? displayName = currentUser?.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final String? email = currentUser?.email?.trim();
    if (email != null && email.isNotEmpty) return email;
    return 'Pengguna Matrix';
  }

  Stream<DatabaseEvent> watchMembers() {
    return rtdbService.ref(ChatsConfig.membersPath).onValue;
  }

  Stream<DatabaseEvent> watchDirectMessages(String peerUid) {
    return rtdbService
        .ref(ChatsConfig.directMessagesPath(currentUid, peerUid))
        .orderByChild('timestamp')
        .onValue;
  }

  // Tambahkan di lib/services/chats_rtdb_service.dart
  Stream<DatabaseEvent> watchAllDirectChats() {
    return rtdbService.ref(ChatsConfig.directChatsPath).onValue;
  }

  Future<void> pushDirectMessage({
    required String peerUid,
    required Map<String, dynamic> payload,
  }) async {
    final DatabaseReference ref = rtdbService
        .ref(ChatsConfig.directMessagesPath(currentUid, peerUid))
        .push();
    await ref.set(payload);
  }

}
