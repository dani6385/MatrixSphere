// matrixsphere/lib/navigations/app_navigation.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
//import 'app_extractor.dart';
import 'app_routes.dart';

class AppNavigation {
  // Mencegah instansiasi kelas karena seluruh metode bersifat static
  //AppNavigation._();

  // ===========================================================================
  // 1. NAVIGASI DASAR (BACK)
  // ===========================================================================

  /// Kembali ke halaman sebelumnya jika memungkinkan; jika tidak ada riwayat,
  /// arahkan dengan aman ke halaman Home.
  static void goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  static Future<T?> goToHome<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.home, extra: targetUid);
  }

  // ===========================================================================
  // 2. AUTENTIKASI (AUTH)
  // ===========================================================================

  static Future<T?> pushToLogin<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.login, extra: targetUid);
  }
  
  static Future<T?> pushToLoginId<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.loginId, extra: targetUid);
  }

  static void goToLoginOption(BuildContext context) {
    context.go(AppRoutes.loginOption);
  }

  static void openForgotPassword(BuildContext context) {
    context.push(AppRoutes.forgotPassword);
  }

  static Future<T?> pushToUserRegistration<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.userRegistration, extra: targetUid);
  }

  static Future<T?> pushToShopRegistration<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.shopRegistration, extra: targetUid);
  }

  static void goToVerifyEmail(BuildContext context) {
    context.go(AppRoutes.verifyEmail);
  }

  // ===========================================================================
  // 3. HALAMAN UTAMA & CABANG SHELL (MATRIX SPHERE)
  // ===========================================================================

  static void goToSystems(BuildContext context) {
    context.go(AppRoutes.system);
  }

  static Future<T?> pushToSystem<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.system);
  }

  // Analytics =================================================================

  static void goToAnalytics(BuildContext context) {
    context.go(AppRoutes.analytics);
  }

  static Future<T?> pushToAnalytics<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.analytics);
  }

  // Monitor ===================================================================

  static Future<T?> pushToMonitor<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.monitor);
  }

  // Attendance ================================================================

  static void goToAttendance(BuildContext context) {
    context.go(AppRoutes.attendance);
  }

  static Future<T?> pushToAttendance<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.attendance);
  }

  static void openAttendanceHistory(BuildContext context) {
    context.push(AppRoutes.attendanceHistory);
  }

  // ===========================================================================
  // 4. HALAMAN UTAMA & CABANG SHELL (SELLER SPHERE)
  // ===========================================================================

  static Future<T?> pushToProduct<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.product);
  }

  static Future<T?> pushToTransaction<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.transaction);
  }

  // ===========================================================================
  // 4. PROFIL & EDIT PROFIL (FULLSCREEN OVER ROOT NAVIGATOR)
  // ===========================================================================

  static void openProfile(BuildContext context) {
    context.push(AppRoutes.profile);
  }

  static Future<T?> pushToUserProfile<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.userProfile);
  }

  // Company ===================================================================

  static Future<T?> pushToCompanyProfile<T extends Object?>(
    BuildContext context, {
    String? targetUid,
    String? incidentId,
  }) {
    return context.push<T>(
      AppRoutes.companyProfile,
      extra: <String, dynamic>{
        if (targetUid != null && targetUid.isNotEmpty) 'targetUid': targetUid,
        if (incidentId != null && incidentId.isNotEmpty)
          'incidentId': incidentId,
        'mode': 'troubleshoot',
      },
    );
  }

  // Managemant ==================================================================

  static void openUserManagement(BuildContext context) {
    context.push(AppRoutes.userManagement);
  }

  static Future<T?> pushToUserManagement<T extends Object?>(
    BuildContext context, {
    String? targetUid,
    String? incidentId,
  }) {
    return context.push<T>(
      AppRoutes.userManagement,
      extra: <String, dynamic>{
        if (targetUid != null && targetUid.isNotEmpty) 'targetUid': targetUid,
        if (incidentId != null && incidentId.isNotEmpty)
          'incidentId': incidentId,
        'mode': 'troubleshoot',
      },
    );
  }

  static void openEditProfile(BuildContext context) {
    context.push(AppRoutes.editProfile);
  }

  static void openEditUserProfile(BuildContext context) {
    context.push(AppRoutes.editUserProfile);
  }

  static void openEditShopProfile(BuildContext context) {
    context.push(AppRoutes.editShopProfile);
  }

  // ===========================================================================
  // 5. PENGATURAN & FITUR UMUM
  // ===========================================================================

  /// Membuka halaman pengaturan (pengganti versi MaterialPageRoute lama).
  // chat / messages ===========================================================
  static void openMessages(BuildContext context) {
    context.push(AppRoutes.messages);
  }

  static Future<T?> pushToChatScreen<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.chats);
  }

  // Settings ==================================================================

  static void goToSettings(BuildContext context, {Object? extra}) {
    context.push(AppRoutes.settings, extra: extra);
  }

  static void openSettings(BuildContext context) {
    context.push(AppRoutes.settings);
  }

  static Future<void> pushToSettings<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.settings);
  }

  // Notification ==============================================================

  static Future<T?> pushToNotification<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.notifications);
  }

  static void openScanQr(BuildContext context) {
    context.push(AppRoutes.scanQr);
  }

  static void openScanFace(BuildContext context) {
    context.push(AppRoutes.scanFace);
  }

  static void openResetPassword(BuildContext context) {
    context.push(AppRoutes.resetPassword);
  }

  static void openHelpCenter(BuildContext context) {
    context.push(AppRoutes.helpCenter);
  }
}
