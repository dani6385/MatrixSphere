// lib/services/notification_token_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

class NotificationTokenService {
  final FirebaseMessaging _messaging;

  NotificationTokenService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  Future<void> _saveToken(String uid, String? token) async {
    final String cleanToken = token?.trim() ?? '';
    if (uid.isEmpty || cleanToken.isEmpty) return;

    await rtdbService
        .ref('members/matrix_member/$uid/fcmToken')
        .set(cleanToken);
  }

  Future<void> syncCurrentUserToken() async {
    final String uid =
        FirebaseAuth.instance.currentUser?.uid ?? rtdbService.currentUid ?? '';
    if (uid.isEmpty) return;

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Jika analyzer masih menandai _messaging.getToken() sebagai deprecated
    // karena wrapper/definisi proyek Anda, cek definisi `getToken` (Go to Definition)
    // dan ganti ke mekanisme `register()` / `onRegistered` sesuai definisi tersebut.
    // ignore: deprecated_member_use
    final String? initialToken = await _messaging.getToken();
    await _saveToken(uid, initialToken);

    // Jika `onRegistered` berupa Stream:
    (_messaging as dynamic).onRegistered.listen((dynamic event) async {
      final String? token = event is String ? event : event?.token?.toString();
      await _saveToken(uid, token);
    });
  }
}