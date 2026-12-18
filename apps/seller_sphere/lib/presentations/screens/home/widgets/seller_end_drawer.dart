// matrixsphere/apps/seller_sphere/lib/navigations/seller_home_end_drawer.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

class SellerHomeEndDrawer extends StatelessWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onOpenShopRegistration;
  final VoidCallback? onLogoutSuccess;
  final String users;

  const SellerHomeEndDrawer({
    super.key,
    this.onOpenLogin,
    this.onOpenShopRegistration,
    this.onLogoutSuccess,
    this.users = 'users',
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
    } catch (e, stack) {
      await rtdbService.logAppError(
        source: 'SellerEndDrawer._handleLogout',
        error: e,
        stackTrace: stack,
      );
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

  String? _firstNonEmpty(List<dynamic> candidates) {
    for (final item in candidates) {
      if (item is String && item.trim().isNotEmpty) {
        return item.trim();
      }
    }
    return null;
  }

  String? _extractBannerUrl({
    required Map<String, dynamic> userData,
    required Map<String, dynamic> approvalData,
    required Map<String, dynamic> shopData,
  }) {
    return _firstNonEmpty([
      shopData['bannerUrl'],
      shopData['banerurl'],
      shopData['banner_url'],
      approvalData['bannerUrl'],
      approvalData['banerurl'],
      approvalData['banner_url'],
      userData['bannerUrl'],
      userData['banerurl'],
      userData['banner_url'],
    ]);
  }

  String? _extractAvatarUrl({
    required User? user,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> shopSphereData,
    required Map<String, dynamic> shopData,
  }) {
    return _firstNonEmpty([
      userData['photoUrl'],
      userData['photoURL'],
      userData['avatarUrl'],
      shopSphereData['photoUrl'],
      shopSphereData['avatarUrl'],
      shopData['logoUrl'],
      shopData['photoUrl'],
      user?.photoURL,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final User? user = authSnapshot.data;
          final bool isLoggedIn = user != null && !user.isAnonymous;

          if (!isLoggedIn) {
            return _buildDrawerContent(
              context: context,
              user: null,
              isLoggedIn: false,
              userData: const {},
              shopSphereData: const {},
              approvalData: const {},
              shopData: const {},
            );
          }

          return StreamBuilder<Map<String, dynamic>?>(
            stream: rtdbService.watchMap('$users/${user.uid}'),
            builder: (context, userSnap) {
              final userData = userSnap.data ?? const <String, dynamic>{};

              return StreamBuilder<Map<String, dynamic>?>(
                stream: rtdbService.watchMap('shop_sphere/${user.uid}'),
                builder: (context, shopSphereSnap) {
                  final shopSphereData =
                      shopSphereSnap.data ?? const <String, dynamic>{};

                  return StreamBuilder<Map<String, dynamic>?>(
                    stream: rtdbService.watchMap(
                      'matrix_shop_approvals/${user.uid}',
                    ),
                    builder: (context, approvalSnap) {
                      final approvalData =
                          approvalSnap.data ?? const <String, dynamic>{};

                      final resolvedShopId = _firstNonEmpty([
                        approvalData['shopId'],
                        userData['shopId'],
                        shopSphereData['shopId'],
                      ]);

                      if (resolvedShopId == null) {
                        return _buildDrawerContent(
                          context: context,
                          user: user,
                          isLoggedIn: true,
                          userData: userData,
                          shopSphereData: shopSphereData,
                          approvalData: approvalData,
                          shopData: const {},
                        );
                      }

                      return StreamBuilder<Map<String, dynamic>?>(
                        stream: rtdbService.watchMap(
                          'seller_sphere/shops/$resolvedShopId',
                        ),
                        builder: (context, shopSnap) {
                          final shopData =
                              shopSnap.data ?? const <String, dynamic>{};
                          return _buildDrawerContent(
                            context: context,
                            user: user,
                            isLoggedIn: true,
                            userData: userData,
                            shopSphereData: shopSphereData,
                            approvalData: approvalData,
                            shopData: shopData,
                          );
                        },
                      );
                    },
                  );
                },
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
    required Map<String, dynamic> userData,
    required Map<String, dynamic> shopSphereData,
    required Map<String, dynamic> approvalData,
    required Map<String, dynamic> shopData,
  }) {
    final String? shopId = _firstNonEmpty([
      approvalData['shopId'],
      userData['shopId'],
      shopSphereData['shopId'],
    ]);

    final String approvalStatus =
        (_firstNonEmpty([
                  approvalData['approvalStatus'],
                  approvalData['verificationStatus'],
                  userData['approvalStatus'],
                  userData['verificationStatus'],
                ]) ??
                '')
            .toLowerCase();

    final bool isApproved =
        (approvalData['isMatrixApproved'] == true ||
            userData['isMatrixApproved'] == true ||
            approvalStatus == 'approved' ||
            approvalStatus == 'terverifikasi' ||
            approvalStatus == 'disetujui') &&
        shopId != null;

    final String? shopName = _firstNonEmpty([
      shopData['shopName'],
      approvalData['shopName'],
      userData['shopName'],
    ]);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildHeader(
          context: context,
          user: user,
          isLoggedIn: isLoggedIn,
          userData: userData,
          shopSphereData: shopSphereData,
          approvalData: approvalData,
          shopData: shopData,
          shopName: shopName,
          isApproved: isApproved,
        ),

        if (!isLoggedIn) ...[
          ListTile(
            leading: const Icon(Icons.login),
            title: const Text('Masuk ke Akun'),
            subtitle: const Text('Login menggunakan akun Shop Sphere'),
            onTap: () {
              Navigator.pop(context);
              if (onOpenLogin != null) {
                onOpenLogin!.call();
              } else {
                AppNavigation.pushToLogin(context);
              }
            },
          ),
          ListTile(
            leading: Icon(
              Icons.add_business_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text(
              'Daftar Toko untuk Berjualan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Ajukan toko baru & tunggu approval MatrixSphere',
            ),
            onTap: () {
              Navigator.pop(context);
              if (onOpenShopRegistration != null) {
                onOpenShopRegistration!.call();
              } else {
                AppNavigation.pushToShopRegistration(context);
              }
            },
          ),
          const Divider(),
        ] else ...[
          // Kartu ringkasan status toko / approval MatrixSphere
          ListTile(
            leading: Icon(
              isApproved ? Icons.verified_rounded : Icons.hourglass_top_rounded,
              color: isApproved
                  ? Colors.green.shade700
                  : Colors.orange.shade700,
            ),
            title: Text(
              isApproved
                  ? (shopName ?? 'Toko Aktif')
                  : (shopName != null
                        ? 'Toko: $shopName'
                        : 'Status Pengajuan Toko'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              isApproved
                  ? 'Disetujui MatrixSphere • Shop ID: $shopId'
                  : (approvalData.isNotEmpty ||
                            userData['hasSellerAccount'] == true
                        ? 'Menunggu approval dari pihak MatrixSphere'
                        : 'Belum mengajukan toko untuk berjualan'),
            ),
          ),

          if (!isApproved && approvalData.isEmpty)
            ListTile(
              leading: Icon(
                Icons.add_business_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text('Daftar Toko untuk Berjualan'),
              subtitle: const Text(
                'Ajukan toko baru & tunggu approval MatrixSphere',
              ),
              onTap: () {
                Navigator.pop(context);
                if (onOpenShopRegistration != null) {
                  onOpenShopRegistration!.call();
                } else {
                  AppNavigation.pushToTransaction(context);
                }
              },
            ),

          ListTile(
            leading: const Icon(Icons.shopping_bag_outlined),
            title: const Text('Pesanan Saya'),
            onTap: () async {
              Navigator.pop(context);
              if (!isApproved) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Fitur penjual aktif setelah toko disetujui oleh MatrixSphere.',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }
              final result = await SellerRoleGuard().evaluateSellerAccess(
                signOutOnReject: false,
              );
              final allowed = result.isAllowed;

              if (!allowed) {
                final msg = (result.rejectMessage ?? '').trim().isNotEmpty
                    ? result.rejectMessage!.trim()
                    : 'Akses ke Seller Sphere ditolak.';
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(msg),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }

              if (allowed && context.mounted) {
                AppNavigation.pushToTransaction(context);
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red.shade700),
            title: Text('Keluar', style: TextStyle(color: Colors.red.shade700)),
            onTap: () => _handleLogout(context),
          ),
        ],
      ],
    );
  }

  Widget _buildHeader({
    required BuildContext context,
    required User? user,
    required bool isLoggedIn,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> shopSphereData,
    required Map<String, dynamic> approvalData,
    required Map<String, dynamic> shopData,
    required String? shopName,
    required bool isApproved,
  }) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final String? bannerUrl = isLoggedIn
        ? _extractBannerUrl(
            userData: userData,
            approvalData: approvalData,
            shopData: shopData,
          )
        : null;
    final String? avatarUrl = isLoggedIn
        ? _extractAvatarUrl(
            user: user,
            userData: userData,
            shopSphereData: shopSphereData,
            shopData: shopData,
          )
        : null;

    final String displayName = isLoggedIn
        ? (_firstNonEmpty([
                userData['displayName'],
                shopSphereData['displayName'],
                user?.displayName,
                shopName,
                user?.email,
                user?.phoneNumber,
              ]) ??
              'Pengguna')
        : 'Tamu / Pembeli';

    final String subtitleText = isLoggedIn
        ? (isApproved && shopName != null
              ? '$shopName • ${user?.email ?? ''}'
              : (user?.email ??
                    user?.phoneNumber ??
                    'ID: ${user!.uid.substring(0, 8)}...'))
        : 'Belum login ke akun Shop Sphere';

    return SizedBox(
      height: 185,
      child: DrawerHeader(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: primaryColor,
          image: bannerUrl != null
              ? DecorationImage(
                  image: NetworkImage(bannerUrl),
                  fit: BoxFit.cover,
                  onError: (_, _) {},
                )
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoggedIn
                ? () {
                    Navigator.pop(context);
                    AppNavigation.pushToUserProfile(context);
                  }
                : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: bannerUrl != null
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
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person,
                                size: 32,
                                color: primaryColor,
                              ),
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
        ),
      ),
    );
  }
}
