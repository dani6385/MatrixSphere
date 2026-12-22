import 'package:flutter/material.dart';

import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_enddrawer.dart';
import 'widgets/attendance_maindrawer.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: AttendanceAppBar(title: 'Attendance'),
      drawer: AttendanceMainDrawer(),
      endDrawer: AttendanceEndDrawer(),
      body: AttendanceBody(),
    );
  }
}
