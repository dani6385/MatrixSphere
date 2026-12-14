// lib/peresentation/screens/home/attendance_end_drawer.dart
import 'package:flutter/material.dart';

class AttendanceEndDrawer extends StatelessWidget {
  const AttendanceEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: const [
          DrawerHeader(
            child: Text('End Drawer'),
          ),
        ],
      ),
    );
  }
}