// matrixsphere/apps/shop_sphere/lib/presentations/screens/accounts/account_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/account_appbar.dart';
import 'widgets/account_body.dart';
import 'widgets/account_end_drawer.dart';
import 'widgets/account_main_drawer.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  Future<void> _handleLogout() async {
    // Jika Anda memakai instance global/DI MatrixSessionAuth yang sama dengan appRouter:
    matrixSessionAuth.signOutSession();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    // Ganti '/login-option' dengan AppRoutes.loginOption jika sudah di-import
    AppNavigation.goToLoginOption(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    // Ganti nilai berikut dengan getter dari instance MatrixSessionAuth Anda:
    final String? shopUid = user?.uid;
    const String? shopId = null;
    const String? sellerEmployeeId = null;
    const String? matrixEmployeeId = null;
    const String? loginMethod = null;

    return Scaffold(
      appBar: AccountAppBar(
        onRefresh: () => setState(() {}),
        onEditProfile: () {},
      ),
      drawer: AccountMainDrawer(
        userName: user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!.trim()
            : 'Admin Matrix',
        userEmail: user?.email ?? 'admin@matrixsphere.local',
        onLogout: _handleLogout,
      ),
      endDrawer: AccountEndDrawer(
        onNotificationsChanged: (val) {},
        onBiometricChanged: (val) {},
        onChangePassword: () => context.push('/reset-password'),
        onClearCache: () {},
      ),
      body: AccountBody(
        fullName: user?.displayName?.trim().isNotEmpty == true
            ? user!.displayName!.trim()
            : 'Admin Matrix',
        email: user?.email ?? 'admin@matrixsphere.local',
        shopUid: shopUid,
        shopId: shopId,
        sellerEmployeeId: sellerEmployeeId,
        matrixEmployeeId: matrixEmployeeId,
        loginMethod: loginMethod,
        onEditProfile: () {},
        onLogout: _handleLogout,
      ),
    );
  }
}
