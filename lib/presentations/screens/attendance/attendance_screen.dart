// lib/peresentation/screens/Wishlist/MatrixAttendance_Wishlist_screen.dart
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_main_drawer.dart';
import 'widgets/attendance_end_drawer.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => AttendanceScreenState();
}

class AttendanceScreenState extends State<AttendanceScreen> {
  @override
  Widget build(BuildContext context) {
    final activeShopId = ('').trim();
    final scopeKey = activeShopId.isNotEmpty ? 'shop_$activeShopId' : 'matrix';

    return Scaffold(
      appBar: AttendanceAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: AttendanceMainDrawer(
        activeRoute: AttendanceDrawerRoute.attendanceHistory,
        appVersion: '1.0.0',
        company: const AttendanceDrawerCompany(
          name: 'PT Matrix Sphere',
          taglineOrAddress: 'Operasional & Lapangan',
          bannerUrl: 'https://example.com/company-banner.jpg',
        ),
        user: const AttendanceDrawerUser(
          name: 'Budi Santoso',
          roleOrEmail: 'Teknisi • budi@contoh.co.id',
          avatarUrl: 'https://example.com/avatar.jpg',
        ),
        onSelectRoute: (route) {
          // Arahkan navigasi sesuai AttendanceDrawerRoute
        },
        onLogout: () {
          // Proses logout
        },
      ),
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
