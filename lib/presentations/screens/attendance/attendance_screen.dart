import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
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
  void _handleSelectRoute(AttendanceDrawerRoute route) {
    switch (route) {
      case AttendanceDrawerRoute.companyProfile:
        AppNavigation.pushToCompanyProfile(context);
        break;
      case AttendanceDrawerRoute.attendanceHome:
      case AttendanceDrawerRoute.attendanceHistory:
      case AttendanceDrawerRoute.leaveRequest:
      case AttendanceDrawerRoute.settings:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeShopId = ('').trim();
    final scopeKey = activeShopId.isNotEmpty ? 'shop_$activeShopId' : 'matrix';

    return Scaffold(
      appBar: AttendanceAppBar(
        onRefreshLocation: () {},
        onOpenDrawer: () {},
        onOpenEndDrawer: () {},
      ),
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
        onSelectRoute: _handleSelectRoute,
        onLogout: () {
          // Proses logout
        },
      ),
      endDrawer: AttendanceEndDrawer(),
      body: AttendanceBody(
        isCameraInitialized: false,
        cameraController: null,
        isLoadingLocation: false,
        isInRange: false,
        distanceToOffice: 0.0,
        isProcessing: false,
        onSubmit: () {},
        onLookupEmployee: (code) async {
          final trimmed = code.trim();
          if (trimmed.isEmpty) return null;
          return rtdbService.getMap('users/$trimmed');
        },
        onAttendanceSubmitted: (record) async {
          if (record == null) return;
          final uid = (record['employeeId'] ?? '').toString().trim();
          if (uid.isEmpty) return;

          final now = DateTime.now();
          final dateKey =
              '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

          await rtdbService.setAttendanceRecord(
            scopeKey: scopeKey,
            uid: uid,
            dateKey: dateKey,
            attendanceData: Map<String, Object?>.from(record),
            shopId: activeShopId.isNotEmpty ? activeShopId : null,
          );
        },
      ),
    );
  }
}
