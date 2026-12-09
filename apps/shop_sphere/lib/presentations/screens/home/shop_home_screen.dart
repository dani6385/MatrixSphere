// matrixsphere/apps/shop_sphere/lib/presentations/screens/home/shop_home_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shop_sphere/navigations/app_extractor.dart';

class _DrawerProfileHeaderData {
  final String name;
  final String subtitle;
  final String photoUrl;
  final String bannerUrl;

  const _DrawerProfileHeaderData({
    required this.name,
    required this.subtitle,
    required this.photoUrl,
    required this.bannerUrl,
  });
}

class ShopHomeScreen extends StatelessWidget {
  final String userId;

  const ShopHomeScreen({
    super.key,
    required this.userId,
  });

  Future<_DrawerProfileHeaderData> _loadHeaderData(
    String uid,
    User? authUser,
  ) async {
    String pickNonEmpty(List<dynamic> items, {String fallback = ''}) {
      for (final item in items) {
        final val = item?.toString().trim() ?? '';
        if (val.isNotEmpty) return val;
      }
      return fallback;
    }

    final db = FirebaseDatabase.instance;
    final userSnap = await db.ref('users/$uid').get();
    final userMap = userSnap.exists && userSnap.value is Map
        ? Map<dynamic, dynamic>.from(userSnap.value as Map)
        : <dynamic, dynamic>{};

    final shopId = pickNonEmpty([userMap['shopId'], userMap['shopUid']]);
    Map<dynamic, dynamic> shopMap = <dynamic, dynamic>{};
    if (shopId.isNotEmpty) {
      final shopSnap = await db.ref('shops/$shopId').get();
      if (shopSnap.exists && shopSnap.value is Map) {
        shopMap = Map<dynamic, dynamic>.from(shopSnap.value as Map);
      }
    }

    final name = pickNonEmpty([
      userMap['name'],
      authUser?.displayName,
      shopMap['shopName'],
      authUser?.email,
    ], fallback: 'Pengguna Shop Sphere');

    final roleOrEmail = pickNonEmpty([
      userMap['role'],
      authUser?.email,
    ], fallback: 'UID: $uid');

    final photoUrl = pickNonEmpty([
      userMap['photoUrl'],
      authUser?.photoURL,
      shopMap['photoUrl'],
    ]);

    final bannerUrl = pickNonEmpty([
      userMap['bannerUrl'],
      shopMap['bannerUrl'],
    ]);

    return _DrawerProfileHeaderData(
      name: name,
      subtitle: roleOrEmail,
      photoUrl: photoUrl,
      bannerUrl: bannerUrl,
    );
  }

  void _openUserProfile(BuildContext context, String uid) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShopUserProfileScreen(targetUid: uid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String activeUid = (currentUser?.uid.trim().isNotEmpty == true)
        ? currentUser!.uid.trim()
        : userId.trim();
    final bool isGuest = activeUid.isEmpty;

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
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ShopEndDrawerHeader(
                isGuest: isGuest,
                activeUid: activeUid,
                currentUser: currentUser,
                onTapProfile: isGuest
                    ? () {
                        Navigator.of(context).pop();
                        context.go(AppRoutes.login);
                      }
                    : () => _openUserProfile(context, activeUid),
                futureData:
                    isGuest ? null : _loadHeaderData(activeUid, currentUser),
              ),
              const SizedBox(height: 8),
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
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Profil Pengguna'),
                  subtitle: const Text('Lihat informasi pribadi & toko'),
                  onTap: () => _openUserProfile(context, activeUid),
                ),
                const Divider(),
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

class _ShopEndDrawerHeader extends StatelessWidget {
  final bool isGuest;
  final String activeUid;
  final User? currentUser;
  final VoidCallback onTapProfile;
  final Future<_DrawerProfileHeaderData>? futureData;

  const _ShopEndDrawerHeader({
    required this.isGuest,
    required this.activeUid,
    required this.currentUser,
    required this.onTapProfile,
    required this.futureData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isGuest) {
      return InkWell(
        onTap: onTapProfile,
        child: SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: theme.colorScheme.primaryContainer),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.10),
                      Colors.black.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: theme.colorScheme.primary,
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Mode Pengunjung',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Ketuk untuk masuk ke akun Shop Sphere',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final fallbackName = currentUser?.displayName?.isNotEmpty == true
        ? currentUser!.displayName!
        : (currentUser?.email ?? 'Pengguna Shop Sphere');
    final fallbackSubtitle = currentUser?.email ?? 'UID: $activeUid';
    final fallbackPhoto = currentUser?.photoURL ?? '';

    return FutureBuilder<_DrawerProfileHeaderData>(
      future: futureData,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final name = data?.name ?? fallbackName;
        final subtitle = data?.subtitle ?? fallbackSubtitle;
        final photoUrl = data?.photoUrl ?? fallbackPhoto;
        final bannerUrl = data?.bannerUrl ?? '';

        return InkWell(
          onTap: onTapProfile,
          child: SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (bannerUrl.isNotEmpty)
                  Image.network(
                    bannerUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: theme.colorScheme.primaryContainer,
                    ),
                  )
                else
                  Container(color: theme.colorScheme.primaryContainer),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.15),
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: theme.colorScheme.surface,
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: theme.colorScheme.primary,
                          backgroundImage: photoUrl.isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl.isEmpty
                              ? const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 28,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white70,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}