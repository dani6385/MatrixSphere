import 'package:flutter/material.dart';

/// Penyimpan key global untuk Scaffold utama aplikasi.
/// Memungkinkan halaman anak (Home, System, Approval, Attendance, Project)
/// membuka drawer atau endDrawer tanpa membuat Scaffold baru.
class AppGlobalScaffold {
  AppGlobalScaffold._();

  static final GlobalKey<ScaffoldState> scaffoldKey =
      GlobalKey<ScaffoldState>();

  static void openDrawer() {
    scaffoldKey.currentState?.openDrawer();
  }

  static void openEndDrawer() {
    scaffoldKey.currentState?.openEndDrawer();
  }

  static void closeDrawer() {
    final state = scaffoldKey.currentState;
    if (state?.isDrawerOpen ?? false) {
      state?.closeDrawer();
    }
    if (state?.isEndDrawerOpen ?? false) {
      state?.closeEndDrawer();
    }
  }
}