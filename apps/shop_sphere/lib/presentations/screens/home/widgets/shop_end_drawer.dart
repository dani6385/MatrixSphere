import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class ShopEndDrawer extends StatelessWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onLogoutSuccess;

  /// Opsional: URL banner kustom (misalnya banner promo atau banner toko).
  /// Jika null, akan mencoba mengambil `bannerUrl` dari Firestore `users/{uid}`
  /// atau kembali ke warna/gradasi tema.
  final String? bannerUrl;

  /// Opsional: path aset lokal jika ingin memakai gambar lokal sebagai banner.
  final String? bannerAssetPath;

  const ShopEndDrawer({
    super.key,
    this.onOpenLogin,
    this.onLogoutSuccess,
    this.bannerUrl,
    this.bannerAssetPath,
  });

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

  ImageProvider? _resolveBannerImage(String? firestoreBannerUrl) {
    final effectiveUrl = (bannerUrl?.trim().isNotEmpty == true)
        ? bannerUrl!.trim()
        : (firestoreBannerUrl?.trim().isNotEmpty == true
              ? firestoreBannerUrl!.trim()
              : null);

    if (effectiveUrl != null) {
      return NetworkImage(effectiveUrl);
    }
    if (bannerAssetPath != null && bannerAssetPath!.trim().isNotEmpty) {
      return AssetImage(bannerAssetPath!.trim());
    }
    return null;
  }

  String? _resolveAvatarUrl(User? user, Map<String, dynamic>? userData) {
    final firestorePhoto =
        userData?['photoUrl'] as String? ?? userData?['photoURL'] as String?;
    if (firestorePhoto != null && firestorePhoto.trim().isNotEmpty) {
      return firestorePhoto.trim();
    }
    if (user?.photoURL != null && user!.photoURL!.trim().isNotEmpty) {
      return user.photoURL!.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          final User? user = snapshot.data;
          final bool isLoggedIn = user != null;

          if (!isLoggedIn) {
            return _buildDrawerContent(
              context: context,
              user: null,
              isLoggedIn: false,
              userData: null,
            );
          }

          // Jika sudah login, dengarkan dokumen profil di Firestore (opsional untuk photoUrl/bannerUrl)
          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, docSnapshot) {
              final userData =
                  docSnapshot.data?.data() as Map<String, dynamic>?;
              return _buildDrawerContent(
                context: context,
                user: user,
                isLoggedIn: true,
                userData: userData,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDrawerContent({
    required BuildContext context,
    required User? user,
    required bool isLoggedIn,
    required Map<String, dynamic>? userData,
  }) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildHeader(context, user, isLoggedIn, userData),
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
              user!.email ?? user.phoneNumber ?? 'Akun Terhubung',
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
            title: Text('Keluar', style: TextStyle(color: Colors.red.shade700)),
            onTap: () => _handleLogout(context),
          ),
        ],
        // Contoh banner kartu di bagian bawah menu drawer
        _buildPromoBannerCard(context),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    User? user,
    bool isLoggedIn,
    Map<String, dynamic>? userData,
  ) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final firestoreBanner = userData?['bannerUrl'] as String?;
    final bannerImage = _resolveBannerImage(firestoreBanner);
    final avatarUrl = _resolveAvatarUrl(user, userData);

    final String displayName = isLoggedIn
        ? ((userData?['displayName'] as String?)?.trim().isNotEmpty == true
              ? (userData!['displayName'] as String).trim()
              : (user!.displayName?.trim().isNotEmpty == true
                    ? user.displayName!
                    : (user.email ?? user.phoneNumber ?? 'Pengguna')))
        : 'Tamu';

    final String subtitleText = isLoggedIn
        ? (user!.email ??
              user.phoneNumber ??
              'ID: ${user.uid.substring(0, 8)}...')
        : 'Belum login ke akun toko';

    return SizedBox(
      height: 185,
      child: DrawerHeader(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: primaryColor,
          image: bannerImage != null
              ? DecorationImage(image: bannerImage, fit: BoxFit.cover)
              : null,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: bannerImage != null
                  ? [
                      Colors.black.withValues(alpha: 0.25),
                      Colors.black.withValues(alpha: 0.72),
                    ]
                  : [primaryColor.withValues(alpha: 0.85), primaryColor],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                child: avatarUrl != null
                    ? ClipOval(
                        child: Image.network(
                          avatarUrl,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Icon(Icons.person, size: 32, color: primaryColor),
                        ),
                      )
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
        ),
      ),
    );
  }

  Widget _buildPromoBannerCard(BuildContext context) {
    final hasCustomBanner =
        (bannerUrl != null && bannerUrl!.trim().isNotEmpty) ||
        (bannerAssetPath != null && bannerAssetPath!.trim().isNotEmpty);

    if (!hasCustomBanner) return const SizedBox.shrink();

    final ImageProvider imageProvider =
        (bannerUrl != null && bannerUrl!.trim().isNotEmpty)
        ? NetworkImage(bannerUrl!.trim())
        : AssetImage(bannerAssetPath!.trim());

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image(
          image: imageProvider,
          height: 110,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
