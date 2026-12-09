// matrixsphere/apps/shop_sphere/lib/presentations/screens/home/shop_home_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

class ShopHomeScreen extends StatelessWidget {
  final String userId;

  const ShopHomeScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final bool isGuest = currentUser == null && userId.trim().isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          Builder(
            builder: (scaffoldContext) => IconButton(
              icon: Icon(
                isGuest ? Icons.menu_rounded : Icons.account_circle_outlined,
              ),
              tooltip: 'Menu Akun',
              onPressed: () => Scaffold.of(scaffoldContext).openEndDrawer(),
            ),
          ),
        ],
      ),
      endDrawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Icon(
                        isGuest
                            ? Icons.person_outline_rounded
                            : Icons.storefront_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isGuest
                          ? 'Mode Pengunjung'
                          : (currentUser?.displayName?.isNotEmpty == true
                              ? currentUser!.displayName!
                              : (currentUser?.email ?? 'Pengguna Shop Sphere')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isGuest
                          ? 'Masuk untuk mengakses fitur lengkap & toko'
                          : 'UID: ${currentUser?.uid ?? userId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              if (isGuest) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.go(AppRoutes.login);
                    },
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Masuk / Login'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ] else ...[
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: Colors.red),
                  title: const Text(
                    'Keluar',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      context.go(AppRoutes.home);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      body: const Center(
        child: Text('Shop Home Screen'),
      ),
    );
  }
}