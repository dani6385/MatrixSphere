// lib/services/profile_rtdb_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/firebase/rtdb_service.dart';
import '../config/profile_config.dart';

class ProfileRtdbService {
  User? get currentUser => FirebaseAuth.instance.currentUser;

  String? resolveUid(String? targetUid) => targetUid ?? rtdbService.currentUid;

  Stream<DatabaseEvent> watchMember(String uid) {
    return rtdbService.ref(ProfileConfig.memberPath(uid)).onValue;
  }
  Future<void> upsertMemberProfile({
    required String uid,
    required Map<String, dynamic> payload,
    String group = 'matrix_member',
  }) async {
    await rtdbService
        .ref('${ProfileConfig.membersPath}/$group/$uid')
        .update(payload);
  }
}
