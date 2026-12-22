// D:/matrixsphere/apps/admin_mikrotik/lib/screens/home/home_end_drawer.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

class HomeEndDrawer extends StatelessWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onLogoutSuccess;
  final String users;

  final String protocolFilter; // 'ALL', 'Hotspot', 'PPPoE'
  final int expiryWindowMinutes; // 15, 30, 60
  final bool autoRefresh;

  final void Function(String protocol) onProtocolFilterChanged;
  final void Function(int minutes) onExpiryWindowChanged;
  final void Function(bool value) onAutoRefreshChanged;
  final VoidCallback onDisconnectAllExpired;

  const HomeEndDrawer({
    super.key,
    required this.protocolFilter,
    required this.expiryWindowMinutes,
    required this.autoRefresh,
    required this.onProtocolFilterChanged,
    required this.onExpiryWindowChanged,
    required this.onAutoRefreshChanged,
    required this.onDisconnectAllExpired,
    this.onOpenLogin,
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
        source: 'HomeEndDrawer._handleLogout',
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

  String? _extractBannerUrl(Map<String, dynamic> rtdbData) {
    final rawUrl = rtdbData['bannerUrl'] ??
        rtdbData['banerurl'] ??
        rtdbData['banner_url'];
    if (rawUrl is String && rawUrl.trim().isNotEmpty) {
      return rawUrl.trim();
    }
    return null;
  }

  String? _extractAvatarUrl(User? user, Map<String, dynamic> rtdbData) {
    final rawPhoto = rtdbData['photoUrl'] ??
        rtdbData['photoURL'] ??
        rtdbData['avatarUrl'];
    if (rawPhoto is String && rawPhoto.trim().isNotEmpty) {
      return rawPhoto.trim();
    }
    final authPhoto = user?.photoURL?.trim();
    if (authPhoto != null && authPhoto.isNotEmpty) {
      return authPhoto;
    }
    return null;
  }

  String _shortUid(String uid) {
    if (uid.isEmpty) return '-';
    return uid.length <= 8 ? uid : '${uid.substring(0, 8)}...';
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final User? user = authSnapshot.data;
          final bool isLoggedIn = user != null;

          if (!isLoggedIn) {
            return _buildDrawerContent(
              context: context,
              user: null,
              isLoggedIn: false,
              rtdbData: const <String, dynamic>{},
            );
          }

          return StreamBuilder<Map<String, dynamic>?>(
            stream: rtdbService.watchMap('$users/${user.uid}'),
            builder: (context, dbSnapshot) {
              final rtdbData = dbSnapshot.data ?? const <String, dynamic>{};
              return _buildDrawerContent(
                context: context,
                user: user,
                isLoggedIn: true,
                rtdbData: rtdbData,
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
    required Map<String, dynamic> rtdbData,
  }) {
    final bool isBlocked = rtdbData['isMatrixBlocked'] == true;
    final String roleLabel = (rtdbData['role'] as String?)?.trim() ?? '';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildHeader(context, user, isLoggedIn, rtdbData, roleLabel, isBlocked),
        if (!isLoggedIn) ...[
          ListTile(
            leading: const Icon(Icons.login),
            title: const Text('Masuk ke Akun'),
            subtitle: const Text('Login untuk akses kontrol & upload voucher'),
            onTap: () {
              Navigator.pop(context);
              if (onOpenLogin != null) {
                onOpenLogin!.call();
              } else {
                AppNavigation.pushToLoginId(context);
              }
            },
          ),
          const Divider(height: 1),
        ] else ...[
          ListTile(
            leading: const Icon(Icons.shopping_bag_outlined),
            title: const Text('Pesanan Saya'),
            onTap: () {
              Navigator.pop(context);
              AppNavigation.pushToTransaction(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red.shade700),
            title: Text(
              'Keluar',
              style: TextStyle(color: Colors.red.shade700),
            ),
            onTap: () => _handleLogout(context),
          ),
          const Divider(height: 1),
        ],
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter & Kontrol Sesi',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 16),
              const Text('Protokol Pengguna'),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'ALL', label: Text('Semua')),
                  ButtonSegment(value: 'Hotspot', label: Text('Hotspot')),
                  ButtonSegment(value: 'PPPoE', label: Text('PPPoE')),
                ],
                selected: {protocolFilter},
                onSelectionChanged: (set) => onProtocolFilterChanged(set.first),
              ),
              const SizedBox(height: 20),
              const Text('Ambang Sesi Akan Berakhir'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [15, 30, 60].map((mins) {
                  return ChoiceChip(
                    label: Text('<= $mins m'),
                    selected: expiryWindowMinutes == mins,
                    onSelected: (_) => onExpiryWindowChanged(mins),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto Refresh (15s)'),
                subtitle: const Text('Sinkronisasi sesi & CPU router'),
                value: autoRefresh,
                onChanged: onAutoRefreshChanged,
              ),
              const Divider(height: 28),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                  ),
                  onPressed:
                      (!isLoggedIn || isBlocked) ? null : onDisconnectAllExpired,
                  icon: const Icon(Icons.link_off_rounded),
                  label: Text(
                    !isLoggedIn
                        ? 'Login untuk Putuskan Sesi'
                        : isBlocked
                            ? 'Akun Diblokir'
                            : 'Putuskan Semua Sesi Expired',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    User? user,
    bool isLoggedIn,
    Map<String, dynamic> rtdbData,
    String roleLabel,
    bool isBlocked,
  ) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final bannerUrl = _extractBannerUrl(rtdbData);
    final avatarUrl = _extractAvatarUrl(user, rtdbData);

    final String displayName = isLoggedIn
        ? ((rtdbData['displayName'] as String?)?.trim().isNotEmpty == true
            ? (rtdbData['displayName'] as String).trim()
            : (user!.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : (user.email ?? user.phoneNumber ?? 'Pengguna')))
        : 'Tamu';

    final String subtitleText = isLoggedIn
        ? (user!.email ??
            user.phoneNumber ??
            'ID: ${_shortUid(user.uid)}')
        : 'Anda belum login (mode preview)';

    return SizedBox(
      height: 196,
      child: DrawerHeader(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: primaryColor,
          image: bannerUrl != null
              ? DecorationImage(
                  image: NetworkImage(bannerUrl),
                  fit: BoxFit.cover,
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
                          Colors.black.withValues(alpha: 0.75),
                        ]
                      : [primaryColor.withValues(alpha: 0.85), primaryColor],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: avatarUrl != null
                            ? ClipOval(
                                child: Image.network(
                                  avatarUrl,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Icon(
                                    Icons.person,
                                    size: 30,
                                    color: primaryColor,
                                  ),
                                ),
                              )
                            : Icon(
                                isLoggedIn
                                    ? Icons.person
                                    : Icons.person_outline,
                                size: 30,
                                color: primaryColor,
                              ),
                      ),
                      if (isLoggedIn && roleLabel.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isBlocked
                                ? Colors.red.withValues(alpha: 0.85)
                                : Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isBlocked ? 'BLOCKED' : roleLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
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
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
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
