import 'package:flutter/material.dart';

enum NotificationCategory {
  system,
  approval,
  telemetry,
  attendance,
  security,
  chat,
}

enum NotificationSeverity {
  info,
  warning,
  critical,
}

@immutable
class NotificationItem {
  final String id;
  final String title;
  final String body;
  final String module;
  final NotificationCategory category;
  final NotificationSeverity severity;
  final DateTime timestamp;
  final bool isRead;
  final int? readAtMs;
  final bool isPinned;
  final String? routeTarget;
  final String? actorName;
  final String? sourcePath; // misal: matrix/employees/W-001 atau telemetry/crashes

  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    this.module = 'System',
    required this.category,
    this.severity = NotificationSeverity.info,
    required this.timestamp,
    this.isRead = false,
    this.readAtMs,
    this.isPinned = false,
    this.routeTarget,
    this.actorName,
    this.sourcePath,
  });

  bool get isUnread => !isRead;

  String get timeLabel {
    final now = DateTime.now();
    final local = timestamp.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(itemDay).inDays;

    String two(int n) => n.toString().padLeft(2, '0');
    if (diffDays == 0) {
      return '${two(local.hour)}:${two(local.minute)}';
    }
    if (diffDays == 1) {
      return 'Kemarin';
    }
    return '${two(local.day)}/${two(local.month)}';
  }

  NotificationItem copyWith({
    String? id,
    String? title,
    String? body,
    String? module,
    NotificationCategory? category,
    NotificationSeverity? severity,
    DateTime? timestamp,
    bool? isRead,
    int? readAtMs,
    bool? isPinned,
    String? routeTarget,
    String? actorName,
    String? sourcePath,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      module: module ?? this.module,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      readAtMs: readAtMs ?? this.readAtMs,
      isPinned: isPinned ?? this.isPinned,
      routeTarget: routeTarget ?? this.routeTarget,
      actorName: actorName ?? this.actorName,
      sourcePath: sourcePath ?? this.sourcePath,
    );
  }

  static NotificationCategory parseCategory(Object? raw) {
    final value = raw?.toString().trim().toLowerCase() ?? '';
    return switch (value) {
      'approval' => NotificationCategory.approval,
      'telemetry' || 'crash' || 'log' => NotificationCategory.telemetry,
      'attendance' || 'absensi' => NotificationCategory.attendance,
      'security' || 'keamanan' => NotificationCategory.security,
      'chat' || 'message' || 'messages' => NotificationCategory.chat,
      _ => NotificationCategory.system,
    };
  }

  static NotificationSeverity parseSeverity(Object? raw) {
    final value = raw?.toString().trim().toLowerCase() ?? '';
    return switch (value) {
      'warning' || 'warn' => NotificationSeverity.warning,
      'critical' || 'error' || 'fatal' => NotificationSeverity.critical,
      _ => NotificationSeverity.info,
    };
  }

  static int? _parseTimestampMs(Object? raw) {
    return switch (raw) {
      int i => i,
      num n => n.toInt(),
      String s =>
        int.tryParse(s.trim()) ?? DateTime.tryParse(s.trim())?.millisecondsSinceEpoch,
      _ => null,
    };
  }

  factory NotificationItem.fromMap({
    required String id,
    required Map<dynamic, dynamic> map,
  }) {
    final category = parseCategory(map['category']);
    final createdAtMs =
        _parseTimestampMs(map['createdAt'] ?? map['timestamp']) ?? 0;
    final readAtMs = _parseTimestampMs(map['readAt']);
    final rawIsRead = map['isRead'];
    final rawIsUnread = map['isUnread'];
    final bool isRead = rawIsRead is bool
        ? rawIsRead
        : (rawIsUnread is bool ? !rawIsUnread : readAtMs != null);

    final rawModule = map['module']?.toString().trim() ?? '';
    final defaultModule = switch (category) {
      NotificationCategory.approval => 'System',
      NotificationCategory.telemetry => 'Monitor',
      NotificationCategory.attendance => 'Attendance',
      NotificationCategory.security => 'Security',
      NotificationCategory.chat => 'Messages',
      NotificationCategory.system => 'System',
    };

    return NotificationItem(
      id: id,
      title: (map['title'] ?? 'Notifikasi').toString().trim(),
      body: (map['body'] ?? map['subtitle'] ?? map['message'] ?? '')
          .toString()
          .trim(),
      module: rawModule.isNotEmpty ? rawModule : defaultModule,
      category: category,
      severity: parseSeverity(map['severity']),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        createdAtMs > 0 ? createdAtMs : DateTime.now().millisecondsSinceEpoch,
      ),
      isRead: isRead,
      readAtMs: readAtMs,
      isPinned: map['isPinned'] == true,
      routeTarget: map['routeTarget']?.toString().trim(),
      actorName: map['actorName']?.toString().trim(),
      sourcePath: map['sourcePath']?.toString().trim(),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'title': title,
      'body': body,
      'module': module,
      'category': category.name,
      'severity': severity.name,
      'createdAt': timestamp.millisecondsSinceEpoch,
      'isRead': isRead,
      if (readAtMs != null) 'readAt': readAtMs,
      if (isPinned) 'isPinned': true,
      if (routeTarget != null && routeTarget!.isNotEmpty)
        'routeTarget': routeTarget,
      if (actorName != null && actorName!.isNotEmpty) 'actorName': actorName,
      if (sourcePath != null && sourcePath!.isNotEmpty)
        'sourcePath': sourcePath,
    };
  }
}
