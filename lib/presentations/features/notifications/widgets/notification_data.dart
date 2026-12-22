import 'package:flutter/material.dart';

enum NotificationCategory {
  system,
  approval,
  telemetry,
  attendance,
  security,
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
  final NotificationCategory category;
  final NotificationSeverity severity;
  final DateTime timestamp;
  final bool isRead;
  final bool isPinned;
  final String? routeTarget;
  final String? actorName;
  final String? sourcePath; // misal: matrix/employees/W-001 atau telemetry/crashes

  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.severity,
    required this.timestamp,
    this.isRead = false,
    this.isPinned = false,
    this.routeTarget,
    this.actorName,
    this.sourcePath,
  });

  NotificationItem copyWith({
    String? id,
    String? title,
    String? body,
    NotificationCategory? category,
    NotificationSeverity? severity,
    DateTime? timestamp,
    bool? isRead,
    bool? isPinned,
    String? routeTarget,
    String? actorName,
    String? sourcePath,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      isPinned: isPinned ?? this.isPinned,
      routeTarget: routeTarget ?? this.routeTarget,
      actorName: actorName ?? this.actorName,
      sourcePath: sourcePath ?? this.sourcePath,
    );
  }
}
