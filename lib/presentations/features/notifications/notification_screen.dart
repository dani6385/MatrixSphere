import 'package:flutter/material.dart';

import 'widgets/notification_appbar.dart';
import 'widgets/notification_body.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final TextEditingController _searchController = TextEditingController();
  NotificationFilterType _filter = NotificationFilterType.all;
  String _query = '';
  int _unreadCount = 3;
  int _markAllReadTick = 0;
  int _clearAllTick = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B141A),
      appBar: NotificationAppBar(
        searchController: _searchController,
        onSearchChanged: (v) => setState(() => _query = v),
        selectedFilter: _filter,
        onFilterChanged: (f) => setState(() => _filter = f),
        unreadCount: _unreadCount,
        onMarkAllRead: () => setState(() => _markAllReadTick++),
        onClearAll: () => setState(() => _clearAllTick++),
      ),
      body: NotificationBody(
        filter: _filter,
        searchQuery: _query,
        markAllReadTick: _markAllReadTick,
        clearAllTick: _clearAllTick,
        onUnreadCountChanged: (count) {
          if (_unreadCount != count && mounted) {
            setState(() => _unreadCount = count);
          }
        },
      ),
    );
  }
}
