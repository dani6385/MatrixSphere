enum NotificationCategory {
  chat,
  attendance,
  profile,
  order,
  system,
}

class AppNotificationModel {
  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final int timestampMs;
  final bool isRead;
  final String? peerUid;
  final String? routeName;

  const AppNotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.timestampMs,
    this.isRead = false,
    this.peerUid,
    this.routeName,
  });

  AppNotificationModel copyWith({
    String? id,
    String? title,
    String? body,
    NotificationCategory? category,
    int? timestampMs,
    bool? isRead,
    String? peerUid,
    String? routeName,
  }) {
    return AppNotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      timestampMs: timestampMs ?? this.timestampMs,
      isRead: isRead ?? this.isRead,
      peerUid: peerUid ?? this.peerUid,
      routeName: routeName ?? this.routeName,
    );
  }
}