import 'package:flutter/material.dart';
//import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/home_drawer_items.dart';

class AppEndDrawer extends StatelessWidget {
  final RtdbService dbService;
  final VoidCallback? onBeforeNavigate;
  final VoidCallback? onRefreshChildData;
  final VoidCallback? onLogoutSuccess;

  AppEndDrawer({
    super.key,
    RtdbService? dbService,
    this.onBeforeNavigate,
    this.onRefreshChildData,
    this.onLogoutSuccess,
  }) : dbService = dbService ?? rtdbService;

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final uid = currentUser?.uid;
    final email = currentUser?.email ?? 'user@email.com';

    if (uid == null) {
      return _buildDrawer(
        context: context,
        displayName: currentUser?.displayName ?? 'Pengguna MatrixSphere',
        email: email,
        photoUrl: currentUser?.photoURL,
        bannerUrl: currentUser?.photoURL,
      );
    }

    return StreamBuilder(
      stream: dbService.ref('members/matrix_member/$uid').onValue,
      builder: (endDrawerContext, snapshot) {
        final rawValue = snapshot.data?.snapshot.value;
        final userData = rawValue is Map<dynamic, dynamic>
            ? rawValue
            : <dynamic, dynamic>{};

        final displayName =
            userData['name']?.toString() ??
            currentUser?.displayName ??
            'Pengguna MatrixSphere';
        final photoUrl =
            userData['photoUrl']?.toString() ?? currentUser?.photoURL;
        final bannerUrl =
            userData['bannerUrl']?.toString() ?? currentUser?.photoURL;

        return _buildDrawer(
          context: endDrawerContext,
          displayName: displayName,
          email: email,
          photoUrl: photoUrl,
          bannerUrl: bannerUrl,
        );
      },
    );
  }

  Widget _buildDrawer({
    required BuildContext context,
    required String displayName,
    required String email,
    required String? photoUrl,
    required String? bannerUrl,
  }) {
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final hasBanner = bannerUrl != null && bannerUrl.isNotEmpty;

    return SharedProjectDrawer(
      header: UserAccountsDrawerHeader(
        decoration: BoxDecoration(
          color: Colors.blue,
          image: hasBanner
              ? DecorationImage(
                  image: NetworkImage(bannerUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.35),
                    BlendMode.darken,
                  ),
                )
              : null,
        ),
        currentAccountPicture: CircleAvatar(
          backgroundColor: Colors.white,
          backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
          child: !hasPhoto
              ? const Icon(Icons.person, size: 40, color: Colors.blue)
              : null,
        ),
        accountName: Text(displayName),
        accountEmail: Text(email),
        onDetailsPressed: () {
          onBeforeNavigate?.call();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            AppNavigation.openUserProfile(context);
          });
        },
      ),
      menuBuilder: (menuContext, currentRoute) {
        return getEndDrawerSideMenuItems(
          menuContext,
          currentRoute: '/home',
          onRefreshChildData: onRefreshChildData,
          onLogoutSuccess: onLogoutSuccess,
        );
      },
    );
  }
/*
  List<SideMenuItem> getEndDrawerSideMenuItems(
    BuildContext menuContext, {
    required String currentRoute,
    VoidCallback? onRefreshChildData,
    VoidCallback? onLogoutSuccess,
  }) {
    return const <SideMenuItem>[];
  }*/
}
