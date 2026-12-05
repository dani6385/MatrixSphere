import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/notifications_cubit.dart';
import 'package:matrix_sphere/logic/cubit/notifications_state.dart';
import 'package:matrix_sphere/models/app_notification_model.dart';
import 'package:matrix_sphere/utils/chat_time_formatter.dart';

class NotificationScreen extends StatelessWidget {
  final void Function(AppNotificationModel item)? onNotificationTap;

  const NotificationScreen({
    super.key,
    this.onNotificationTap,
  });

  IconData _categoryIcon(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.chat:
        return Icons.chat_bubble_outline;
      case NotificationCategory.attendance:
        return Icons.fingerprint;
      case NotificationCategory.profile:
        return Icons.badge_outlined;
      case NotificationCategory.order:
        return Icons.shopping_bag_outlined;
      case NotificationCategory.system:
        return Icons.notifications_none;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NotificationsCubit>(
      create: (_) => NotificationsCubit()..initNotifications(),
      child: BlocConsumer<NotificationsCubit, NotificationsState>(
        listener: (context, state) {
          if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          }
        },
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Notifikasi'),
              actions: [
                if (state.unreadCount > 0)
                  TextButton(
                    onPressed: () =>
                        context.read<NotificationsCubit>().markAllAsRead(),
                    child: const Text('Tandai dibaca'),
                  ),
              ],
            ),
            body: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.items.isEmpty
                    ? const Center(
                        child: Text('Belum ada notifikasi.'),
                      )
                    : ListView.separated(
                        itemCount: state.items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final AppNotificationModel item = state.items[index];
                          final String timeLabel =
                              ChatTimeFormatter.formatThreadTime(
                            item.timestampMs,
                          );

                          return ListTile(
                            tileColor: item.isRead
                                ? null
                                : Theme.of(context)
                                    .colorScheme
                                    .primaryContainer
                                    .withValues(alpha: 0.22),
                            leading: CircleAvatar(
                              child: Icon(_categoryIcon(item.category)),
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: item.isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              item.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: timeLabel.isEmpty
                                ? null
                                : Text(
                                    timeLabel,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                            onTap: () {
                              context
                                  .read<NotificationsCubit>()
                                  .markAsRead(item.id);
                              onNotificationTap?.call(item);
                            },
                          );
                        },
                      ),
          );
        },
      ),
    );
  }
}