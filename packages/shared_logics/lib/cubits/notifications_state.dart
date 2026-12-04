// lib/logic/cubit/notifications_state.dart
import 'package:shared_models/shared_models.dart';

class NotificationsState {
  final List<AppNotificationModel> items;
  final bool isLoading;
  final String? errorMessage;

  const NotificationsState({
    this.items = const <AppNotificationModel>[],
    this.isLoading = true,
    this.errorMessage,
  });

  int get unreadCount => items.where((item) => !item.isRead).length;

  NotificationsState copyWith({
    List<AppNotificationModel>? items,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}