import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class ShopEndDrawer extends StatelessWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onLogoutSuccess;

  const ShopEndDrawer({super.key, this.onOpenLogin, this.onLogoutSuccess});

  Future<void> _handleLogout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Anda telah keluar dari akun.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        onLogoutSuccess?.call();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal keluar: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          final User? user = snapshot.data;
          final bool isLoggedIn = user != null;

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _buildHeader(context, user, isLoggedIn),
              if (!isLoggedIn) ...[
                ListTile(
                  leading: const Icon(Icons.login),
                  title: const Text('Masuk ke Akun'),
                  subtitle: const Text('Login untuk melihat pesanan & profil'),
                  onTap: () {
                    Navigator.pop(context);
                    if (onOpenLogin != null) {
                      onOpenLogin!.call();
                    } else {
                      AppNavigation.pushToLogin(context);
                    }
                  },
                ),
                const Divider(),
              ] else ...[
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Profil Saya'),
                  subtitle: Text(
                    user.email ?? user.phoneNumber ?? 'Akun Terhubung',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    // Arahkan ke halaman profil
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.shopping_bag_outlined),
                  title: const Text('Pesanan Saya'),
                  onTap: () {
                    Navigator.pop(context);
                    // Arahkan ke halaman riwayat pesanan
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.logout, color: Colors.red.shade700),
                  title: Text(
                    'Keluar',
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  onTap: () => _handleLogout(context),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, User? user, bool isLoggedIn) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final String displayName = isLoggedIn
        ? (user!.displayName?.trim().isNotEmpty == true
              ? user.displayName!
              : (user.email ?? user.phoneNumber ?? 'Pengguna'))
        : 'Tamu';
    final String subtitleText = isLoggedIn
        ? (user!.email ??
              user.phoneNumber ??
              'ID: ${user.uid.substring(0, 8)}...')
        : 'Belum login ke akun toko';

    return DrawerHeader(
      decoration: BoxDecoration(color: primaryColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white,
            backgroundImage:
                (isLoggedIn &&
                    user!.photoURL != null &&
                    user.photoURL!.isNotEmpty)
                ? NetworkImage(user.photoURL!)
                : null,
            child:
                (isLoggedIn &&
                    user!.photoURL != null &&
                    user.photoURL!.isNotEmpty)
                ? null
                : Icon(
                    isLoggedIn ? Icons.person : Icons.person_outline,
                    size: 32,
                    color: primaryColor,
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitleText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
