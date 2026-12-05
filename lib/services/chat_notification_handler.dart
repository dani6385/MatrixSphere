// lib/services/chat_notification_handler.dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class ChatNotificationHandler {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (_) {
        navigatorKey.currentState?.pushNamed('/chats');
      },
    );

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'chats_channel',
      'Pesan Obrolan',
      description: 'Notifikasi pesan baru anggota dan project',
      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final RemoteNotification? notif = message.notification;
      if (notif == null) return;

      _localNotifications.show(
        id: notif.hashCode,
        title: notif.title ?? 'Pesan Baru',
        body: notif.body ?? '',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'chats_channel',
            'Pesan Obrolan',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((_) {
      navigatorKey.currentState?.pushNamed('/chats');
    });
  }
}