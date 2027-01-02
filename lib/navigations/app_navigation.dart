// matrixsphere/lib/navigations/app_navigation.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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

  static Future<T?> pushLoginOption<T extends Object?>(BuildContext context) {
    return GoRouter.of(context).push<T>(AppRoutes.loginOption);
  }

  static void goToLoginOption(BuildContext context) {
    GoRouter.of(context).go(AppRoutes.loginOption);
  }

  static Future<T?> pushToLogin<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return GoRouter.of(context).push<T>(AppRoutes.login, extra: targetUid);
  }

  static void goToLogin(BuildContext context) {
    GoRouter.of(context).go(AppRoutes.login);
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

  static Future<T?> pushToAnalytics<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.analytics);
  }
  // Analytics =================================================================

  /*static void goToAnalytics(BuildContext context) {
    context.go(AppRoutes.analytics);
  }

  static Future<T?> pushToAnalytics<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.analytics);
  }*/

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

  static Future<T?> pushToAttendanceHistory<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.attendanceHistory);
  }

  static void openAttendanceHistory(BuildContext context) {
    context.push(AppRoutes.attendanceHistory);
  }

  static Future<T?> pushToLogger<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.logger);
  }

  // ===========================================================================
  // 3. HALAMAN UTAMA & CABANG SHELL (SELLER SPHERE)
  // ===========================================================================
  static Future<T?> pushToLiveStreaming<T>(BuildContext context) {
    return context.push<T>(AppRoutes.streaming);
  }

  static Future<T?> pushToProduct<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.product);
  }
static Future<T?> pushToProductDetail<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.productDetail);
  }
  static Future<T?> pushToTransaction<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.transaction);
  }

  static Future<T?> pushToCatalog<T>(BuildContext context) {
    return context.push<T>(AppRoutes.catalog);
  }

  static Future<T?> pushToStockProduct<T>(BuildContext context) {
    return context.push<T>(AppRoutes.stockProduct);
  }

  static Future<T?> pushToSimulation<T>(BuildContext context) {
    return context.push<T>(AppRoutes.simulation);
  }

  static Future<T?> pushToFinancial<T>(BuildContext context) {
    return context.push<T>(AppRoutes.financial);
  }

  static Future<T?> pushToCompanySeller<T>(BuildContext context) {
    return context.push<T>(AppRoutes.financial);
  }

  // ===========================================================================
  // 4. HALAMAN UTAMA & CABANG SHELL (SHOP SPHERE)
  // ===========================================================================
  static Future<T?> pushToCategory<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.transaction);
  }

  static Future<T?> pushToExplore<T>(BuildContext context) {
    return context.push<T>(AppRoutes.explore);
  }

  static Future<T?> pushToAccount<T>(BuildContext context) {
    return context.push<T>(AppRoutes.account);
  }
  static Future<T?> pushToSearching<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.searching);
  }

  static Future<T?> pushToCart<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.cart);
  }

  static Future<T?> pushToWallet<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.wallet);
  }

  static Future<T?> pushToPromos<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.promos);
  }

  static Future<T?> pushToFollowStore<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.followStore);
  }

  static Future<T?> pushToWishlist<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.wishlist);
  }

  static Future<T?> pushToRecentlyViewed<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.recentlyViewed);
  }

  static Future<T?> pushToOrders<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.orders);
  }

  static Future<T?> pushToAddresses<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.addresses);
  }

  static Future<T?> pushToReviews<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.reviews);
  }

  static Future<T?> pushToResolutionCenter<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.resolutionCenter);
  }

  static Future<T?> pushToHelp<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.help);
  }

  static Future<T?> pushToAbout<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.about);
  }

  // ===========================================================================
  // 4. HALAMAN UTAMA & CABANG SHELL (ADMIN MIKROTIK)
  // ===========================================================================
  static Future<T?> pushToPPPoE<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.pppoe);
  }

  static Future<T?> pushToSecrets<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.secrets);
  }

  static Future<T?> pushToHotspot<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.hotspot);
  }

  static Future<T?> pushToDhcpLeases<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.dhcpLeases);
  }

  static Future<T?> pushToInterfaces<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.interfaces);
  }

  static Future<T?> pushToBridges<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.bridges);
  }

  static Future<T?> pushToFirewall<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.firewall);
  }

  static Future<T?> pushToNat<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.nat);
  }

  static Future<T?> pushToMikrotikConfig<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.mikrotikConfig);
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

  static Future<T?> pushToEditUserProfile<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.editUserProfile);
  }

  // Company ===================================================================

  static Future<T?> pushToCompanyProfile<T extends Object?>(
    BuildContext context, {
    String? targetUid,
    bool readOnly = false,
  }) {
    final uri = Uri(
      path: AppRoutes.companyProfile,
      queryParameters: <String, String>{
        if (targetUid != null && targetUid.trim().isNotEmpty)
          'uid': targetUid.trim(),
        if (readOnly) 'readonly': 'true',
      },
    );
    return context.push<T>(
      uri.queryParameters.isEmpty ? AppRoutes.companyProfile : uri.toString(),
    );
  }

  // Managemant ==================================================================
  static Future<T?> pushToManagement<T extends Object?>(
    BuildContext context, {
    String? targetUid,
    String? shopId,
  }) {
    final params = <String, String>{
      if (targetUid != null && targetUid.trim().isNotEmpty)
        'uid': targetUid.trim(),
      if (shopId != null && shopId.trim().isNotEmpty) 'shopId': shopId.trim(),
    };
    final location = params.isEmpty
        ? AppRoutes.management
        : Uri(
            path: AppRoutes.management,
            queryParameters: params,
          ).toString();

    return GoRouter.of(context).push<T>(location);
  }

  static void openManagementUser(BuildContext context) {
    context.push(AppRoutes.managementUser);
  }

  static Future<T?> pushToManagementUser<T extends Object?>(
    BuildContext context, {
    String? targetUid,
  }) {
    return context.push<T>(AppRoutes.managementUser);
  }

  static void openEditProfile(BuildContext context) {
    context.push(AppRoutes.editProfile);
  }

  static void openEditUserProfile(BuildContext context) {
    context.push(AppRoutes.editUserProfile);
  }

  // ===========================================================================
  // 5. PENGATURAN & FITUR UMUM
  // ===========================================================================

  /// Membuka halaman pengaturan (pengganti versi MaterialPageRoute lama).
  // chat / chating ============================================================
  static void openchating(BuildContext context) {
    context.push(AppRoutes.chats);
  }

  static Future<T?> pushTochating<T extends Object?>(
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
