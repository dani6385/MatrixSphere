import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/firebase/rtdb_service.dart';
import '../config/chats_config.dart';

class ChatsRtdbService {
  User? get currentUser => FirebaseAuth.instance.currentUser;

  String get currentUid =>
      currentUser?.uid ?? rtdbService.currentUid ?? '';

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

  Stream<DatabaseEvent> watchProjects() {
    return rtdbService.ref(ChatsConfig.projectsPath).onValue;
  }

  Stream<DatabaseEvent> watchDirectMessages(String peerUid) {
    return rtdbService
        .ref(ChatsConfig.directMessagesPath(currentUid, peerUid))
        .orderByChild('timestamp')
        .onValue;
  }

  Stream<DatabaseEvent> watchProjectMessages(String projectId) {
    return rtdbService
        .ref(ChatsConfig.projectMessagesPath(projectId))
        .orderByChild('timestamp')
        .onValue;
  }

  Future<void> pushDirectMessage({
    required String peerUid,
    required Map<String, dynamic> payload,
  }) async {
    final DatabaseReference ref =
        rtdbService.ref(ChatsConfig.directMessagesPath(currentUid, peerUid)).push();
    await ref.set(payload);
  }

  Future<void> pushProjectMessage({
    required String projectId,
    required Map<String, dynamic> payload,
  }) async {
    final DatabaseReference ref =
        rtdbService.ref(ChatsConfig.projectMessagesPath(projectId)).push();
    await ref.set(payload);
  }
}