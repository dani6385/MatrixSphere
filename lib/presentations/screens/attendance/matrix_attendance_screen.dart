// matrixsphere/apps/MatrixAttendance_sphere/lib/peresentation/screens/Wishlist/MatrixAttendance_Wishlist_screen.dart
import 'package:flutter/material.dart';
import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_main_drawer.dart';
import 'widgets/attendance_end_drawer.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: AttendanceAppBar(),
      drawer: AttendanceMainDrawer(),
      endDrawer: AttendanceEndDrawer(),
      body: AttendanceBody(),
    );
  }
}