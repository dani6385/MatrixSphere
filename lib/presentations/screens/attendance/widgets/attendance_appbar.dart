import 'package:flutter/material.dart';
import '../data/attendance_data.dart';

class AttendanceAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onRefreshLocation;
  final VoidCallback? onOpenEndDrawer;

  const AttendanceAppBar({
    super.key,
    this.onRefreshLocation,
    this.onOpenEndDrawer,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(AttendanceHardcodeData.appTitle),
      backgroundColor: Colors.blueAccent,
      foregroundColor: Colors.white,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh Lokasi',
          onPressed: onRefreshLocation ?? () {},
        ),
        Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Panel Absensi',
            onPressed: onOpenEndDrawer ?? () => Scaffold.of(ctx).openEndDrawer(),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
