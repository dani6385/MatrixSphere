// lib/peresentation/screens/attendance/widgets/matrix_attendance_appbar.dart
import 'package:flutter/material.dart';

class AttendanceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AttendanceAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Attendance'),
      actions: [
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () {
              Scaffold.of(context).openEndDrawer();
            },
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
