// lib/peresentation/screens/attendance/attendance_main_drawer.dart
import 'package:flutter/material.dart';

class AttendanceMainDrawer extends StatelessWidget {
  const AttendanceMainDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: const [
          DrawerHeader(
            child: Text('Main Menu'),
          ),
        ],
      ),
    );
  }
}