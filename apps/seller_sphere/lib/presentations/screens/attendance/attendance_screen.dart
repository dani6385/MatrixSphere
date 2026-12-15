// matrixsphere/apps/MatrixAttendance_sphere/lib/peresentation/screens/Wishlist/MatrixAttendance_Wishlist_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_main_drawer.dart';
import 'widgets/attendance_end_drawer.dart';

class AttendanceScreen extends StatefulWidget {
  final String? shopId; // Opsional: isi jika absensi milik toko tertentu
  const AttendanceScreen({super.key, this.shopId});

  @override
  State<AttendanceScreen> createState() => AttendanceScreenState();
}

class AttendanceScreenState extends State<AttendanceScreen> {
  @override
  Widget build(BuildContext context) {
    final activeShopId = (widget.shopId ?? '').trim();
    final scopeKey = activeShopId.isNotEmpty ? 'shop_$activeShopId' : 'matrix';

    return Scaffold(
      appBar: AttendanceAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: AttendanceMainDrawer(),
      endDrawer: AttendanceEndDrawer(),
      body: AttendanceBody(
        onLookupEmployee: (code) async {
          final trimmed = code.trim();
          if (trimmed.isEmpty) return null;
          return rtdbService.getMap('users/$trimmed');
        },
        onAttendanceSubmitted: (record) async {
          final uid = (record['employeeId'] ?? '').toString().trim();
          if (uid.isEmpty) return;

          final now = DateTime.now();
          final dateKey =
              '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

          await rtdbService.setAttendanceRecord(
            scopeKey: scopeKey,
            uid: uid,
            dateKey: dateKey,
            attendanceData: record,
            shopId: activeShopId.isNotEmpty ? activeShopId : null,
          );
        },
      ),
    );
  }
}
