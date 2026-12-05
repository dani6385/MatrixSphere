// lib/logic/cubit/notifications_cubit.dart
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/models/app_notification_model.dart';
import 'package:shared_services/shared_services.dart';
import 'notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  StreamSubscription<DatabaseEvent>? _directChatsSub;
  final Set<String> _readIds = <String>{};
  final List<AppNotificationModel> _manualItems = <AppNotificationModel>[];
  List<AppNotificationModel> _chatItems = const <AppNotificationModel>[];

  NotificationsCubit() : super(const NotificationsState());

  String get _currentUid =>
      FirebaseAuth.instance.currentUser?.uid ?? rtdbService.currentUid ?? '';

  void initNotifications() {
    final String myUid = _currentUid;
    emit(state.copyWith(isLoading: true, clearError: true));

    _directChatsSub?.cancel();
    if (myUid.isEmpty) {
      emit(state.copyWith(isLoading: false, items: _mergeAndSort()));
      return;
    }

    _directChatsSub = rtdbService.ref('chats/direct').onValue.listen(
      (DatabaseEvent event) {
        final Object? raw = event.snapshot.value;
        final List<AppNotificationModel> parsed = <AppNotificationModel>[];

        if (raw is Map) {
          raw.forEach((dynamic threadIdRaw, dynamic threadDataRaw) {
            final String threadId = threadIdRaw.toString();
            final List<String> parts = threadId.split('_');
            if (!parts.contains(myUid) || threadDataRaw is! Map) return;

            final Object? messagesRaw = threadDataRaw['messages'];
            if (messagesRaw is! Map) return;

            final String peerUid = parts.firstWhere(
              (id) => id.isNotEmpty && id != myUid,
              orElse: () => myUid,
            );

            messagesRaw.forEach((dynamic msgIdRaw, dynamic msgValRaw) {
              if (msgValRaw is! Map) return;
              final String senderId = msgValRaw['senderId']?.toString() ?? '';
              if (senderId.isEmpty || senderId == myUid) return;

              final String msgId = '${threadId}_${msgIdRaw.toString()}';
              final String senderName =
                  msgValRaw['senderName']?.toString().trim().isNotEmpty == true
                      ? msgValRaw['senderName'].toString().trim()
                      : 'Pesan Baru';
              final String text = msgValRaw['text']?.toString().trim() ?? '';
              if (text.isEmpty) return;

              final Object? tsRaw = msgValRaw['timestamp'];
              final int timestampMs = tsRaw is int
                  ? tsRaw
                  : (tsRaw is num ? tsRaw.toInt() : 0);

              parsed.add(
                AppNotificationModel(
                  id: msgId,
                  title: senderName,
                  body: text,
                  category: NotificationCategory.chat,
                  timestampMs: timestampMs,
                  isRead: _readIds.contains(msgId),
                  peerUid: peerUid,
                ),
              );
            });
          });
        }

        _chatItems = parsed;
        emit(state.copyWith(isLoading: false, items: _mergeAndSort()));
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  void pushLocalNotification(AppNotificationModel item) {
    _manualItems.removeWhere((existing) => existing.id == item.id);
    _manualItems.add(item.copyWith(isRead: _readIds.contains(item.id)));
    emit(state.copyWith(items: _mergeAndSort()));
  }

  void markAsRead(String id) {
    _readIds.add(id);
    emit(state.copyWith(items: _mergeAndSort()));
  }

  void markAllAsRead() {
    for (final item in state.items) {
      _readIds.add(item.id);
    }
    emit(state.copyWith(items: _mergeAndSort()));
  }

  List<AppNotificationModel> _mergeAndSort() {
    final List<AppNotificationModel> combined = <AppNotificationModel>[
      ..._chatItems.map((e) => e.copyWith(isRead: _readIds.contains(e.id))),
      ..._manualItems.map((e) => e.copyWith(isRead: _readIds.contains(e.id))),
    ]..sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    return combined;
  }

  @override
  Future<void> close() async {
    await _directChatsSub?.cancel();
    return super.close();
  }
}