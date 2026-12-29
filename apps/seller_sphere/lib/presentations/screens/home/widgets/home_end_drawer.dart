import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';
import 'package:shared_services/shared_services.dart';

class HomeEndDrawer extends StatefulWidget {
  final List<SellerNotificationItem> notifications;
  final VoidCallback onMarkAllRead;
  final ValueChanged<String> onQuickFilterStock;
  final VoidCallback? onOpenUserProfile;
  final VoidCallback? onLogin;
  final Future<void> Function()? onLogout;
  final VoidCallback? onOpenShopRegistration;
  final String userName;
  final String userEmail;
  final String? userBannerUrl;
  final String? userPhotoUrl;

  const HomeEndDrawer({
    super.key,
    required this.notifications,
    required this.onMarkAllRead,
    required this.onQuickFilterStock,
    this.onOpenUserProfile,
    this.onLogin,
    this.onLogout,
    this.onOpenShopRegistration,
    this.userName = 'Nama User',
    this.userEmail = 'user@sellersphere.id',
    this.userBannerUrl,
    this.userPhotoUrl,
  });

  @override
  State<HomeEndDrawer> createState() => _HomeEndDrawerState();
}

class _HomeEndDrawerState extends State<HomeEndDrawer> {
  String? _autoSignedOutUid;
  bool _isAutoSigningOut = false;

  bool _isPlaceholder(String? value, String fallback) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ||
        trimmed == fallback ||
        trimmed.contains('https://.../');
  }

  void _triggerAutoLogoutIfMissingShopId(User user) {
    final uid = user.uid.trim();
    if (_isAutoSigningOut || _autoSignedOutUid == uid) return;
    _isAutoSigningOut = true;
    _autoSignedOutUid = uid;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_performAutoLogout());
    });
  }

  Future<void> _performAutoLogout() async {
    final messenger = mounted ? ScaffoldMessenger.maybeOf(context) : null;
    final router = mounted ? GoRouter.of(context) : null;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    matrixSessionAuth.signOutSession();
    SellerRoleGuard.instance.clearSession();

    if (mounted) {
      setState(() => _isAutoSigningOut = false);
    } else {
      _isAutoSigningOut = false;
    }

    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Anda belum memiliki toko.'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Daftar Toko',
            onPressed: () => router?.push(AppRoutes.shopRegistration),
          ),
        ),
      );
  }

  void _handleOpenUserProfile(BuildContext context, bool isLoggedIn) {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    if (!isLoggedIn) {
      if (widget.onLogin != null) {
        widget.onLogin!();
      } else {
        router.push(AppRoutes.loginOption);
      }
      return;
    }
    if (widget.onOpenUserProfile != null) {
      widget.onOpenUserProfile!();
    } else {
      AppNavigation.pushToUserProfile(context);
    }
  }

  void _handleLogin(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    if (widget.onLogin != null) {
      widget.onLogin!();
    } else {
      router.push(AppRoutes.loginOption);
    }
  }

  void _handleOpenShopRegistration(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    if (widget.onOpenShopRegistration != null) {
      widget.onOpenShopRegistration!();
    } else {
      router.push(AppRoutes.shopRegistration);
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text(
          'Anda akan keluar dari sesi Seller Sphere dan kembali ke mode tamu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    final router = GoRouter.of(context);
    Navigator.pop(context);

    try {
      if (widget.onLogout != null) {
        await widget.onLogout!();
      } else {
        await FirebaseAuth.instance.signOut();
        matrixSessionAuth.signOutSession();
        SellerRoleGuard.instance.clearSession();
      }
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Berhasil logout. Anda sekarang dalam mode tamu.'),
          ),
        );
      router.go(AppRoutes.home);
    } catch (e) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal logout: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, authSnapshot) {
          final user = authSnapshot.data;
          if (user == null) {
            _autoSignedOutUid = null;
          }

          return ListenableBuilder(
            listenable: SellerRoleGuard.instance,
            builder: (context, _) {
              final guard = SellerRoleGuard.instance;
              final session = guard.session;

              // Jika UID sudah selesai diverifikasi RTDB namun belum memiliki
              // shopId, segera logout otomatis dan tampilkan kembali sebagai
              // tamu (tombol kembali menjadi Login).
              final missingShopId =
                  user != null &&
                  !guard.isSyncing &&
                  guard.syncedUid == user.uid.trim() &&
                  !session.hasValidShopId;

              if (missingShopId) {
                _triggerAutoLogoutIfMissingShopId(user);
              }

              final isLoggedIn = user != null && !missingShopId;

              final displayName = isLoggedIn
                  ? (user.displayName?.trim().isNotEmpty == true
                        ? user.displayName!.trim()
                        : (!_isPlaceholder(widget.userName, 'Nama User')
                              ? widget.userName
                              : (user.email?.split('@').first ?? 'Pengguna')))
                  : 'Tamu Seller Sphere';

              final displayEmail = isLoggedIn
                  ? (user.email?.trim().isNotEmpty == true
                        ? user.email!.trim()
                        : (!_isPlaceholder(
                                widget.userEmail,
                                'user@sellersphere.id',
                              )
                              ? widget.userEmail
                              : 'UID: ${user.uid}'))
                  : 'Belum login • Masuk akun Shop Sphere';

              final resolvedPhotoUrl =
                  isLoggedIn && user.photoURL?.trim().isNotEmpty == true
                  ? user.photoURL!.trim()
                  : (isLoggedIn && !_isPlaceholder(widget.userPhotoUrl, '')
                        ? widget.userPhotoUrl
                        : null);

              final resolvedBannerUrl =
                  !_isPlaceholder(widget.userBannerUrl, '')
                  ? widget.userBannerUrl
                  : null;

              final String statusLabel;
              final Color statusColor;
              if (!isLoggedIn) {
                statusLabel = 'Mode Tamu';
                statusColor = Colors.amberAccent;
              } else if (session.canAccessSellerSphere) {
                statusLabel = 'Seller • ${session.shopId}';
                statusColor = Colors.tealAccent;
              } else if (session.hasValidShopId &&
                  !session.isShopApprovedByMatrix) {
                statusLabel = 'Pending Approval • ${session.shopId}';
                statusColor = Colors.orangeAccent;
              } else {
                statusLabel = 'Memeriksa Toko...';
                statusColor = Colors.amberAccent;
              }

              final showShopRegSubtitle =
                  isLoggedIn &&
                      session.hasValidShopId &&
                      !session.isShopApprovedByMatrix
                  ? 'Toko ${session.shopId} menunggu approval Divisi 9'
                  : (isLoggedIn && session.canAccessSellerSphere)
                  ? 'Kelola / ajukan toko tambahan Seller Sphere'
                  : 'Daftar toko baru untuk akses penuh Seller Sphere';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildUserHeader(
                    context: context,
                    colorScheme: colorScheme,
                    isLoggedIn: isLoggedIn,
                    displayName: displayName,
                    displayEmail: displayEmail,
                    photoUrl: resolvedPhotoUrl,
                    bannerUrl: resolvedBannerUrl,
                    statusLabel: statusLabel,
                    statusColor: statusColor,
                  ),

                  // Bagian Aksi Akun & Shop Registration
                  ListTile(
                    leading: Icon(
                      Icons.add_business_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text(
                      'Shop Registration',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      showShopRegSubtitle,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _handleOpenShopRegistration(context),
                  ),
                  const Divider(height: 1),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Notifikasi & Aksi Cepat',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              TextButton(
                                onPressed: widget.onMarkAllRead,
                                child: const Text('Tandai dibaca'),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                label: const Text('Semua Stok'),
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onQuickFilterStock('all');
                                },
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                ),
                                label: const Text('Stok Menipis'),
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onQuickFilterStock('low');
                                },
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.block_rounded,
                                  size: 16,
                                ),
                                label: const Text('Habis'),
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onQuickFilterStock('out');
                                },
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: widget.notifications.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = widget.notifications[index];
                              return ListTile(
                                tileColor: item.isUnread
                                    ? colorScheme.primaryContainer.withValues(
                                        alpha: 0.25,
                                      )
                                    : null,
                                leading: Icon(
                                  item.isUnread
                                      ? Icons.mark_email_unread_outlined
                                      : Icons.drafts_outlined,
                                ),
                                title: Text(
                                  item.title,
                                  style: TextStyle(
                                    fontWeight: item.isUnread
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.subtitle}\n${item.timeAgo}',
                                ),
                                isThreeLine: true,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Footer Tombol Login / Logout
                  const Divider(height: 1),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: isLoggedIn
                          ? FilledButton.tonalIcon(
                              onPressed: () => _handleLogout(context),
                              icon: const Icon(Icons.logout_rounded),
                              label: const Text('Logout'),
                            )
                          : FilledButton.icon(
                              onPressed: () => _handleLogin(context),
                              icon: const Icon(Icons.login_rounded),
                              label: const Text('Login Akun Shop Sphere'),
                            ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildUserHeader({
    required BuildContext context,
    required ColorScheme colorScheme,
    required bool isLoggedIn,
    required String displayName,
    required String displayEmail,
    required String? photoUrl,
    required String? bannerUrl,
    required String statusLabel,
    required Color statusColor,
  }) {
    final hasBanner = bannerUrl != null && bannerUrl.trim().isNotEmpty;
    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;

    return Material(
      color: colorScheme.primaryContainer,
      child: InkWell(
        onTap: () => _handleOpenUserProfile(context, isLoggedIn),
        child: SizedBox(
          height: 210,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasBanner)
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
                )
              else
                _fallbackBanner(colorScheme),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.16),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colorScheme.surface,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasPhoto
                                ? Image.network(
                                    photoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.person_rounded,
                                      size: 30,
                                      color: colorScheme.primary,
                                    ),
                                  )
                                : Icon(
                                    Icons.person_rounded,
                                    size: 30,
                                    color: colorScheme.primary,
                                  ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isLoggedIn ? 'User Profile' : 'Masuk',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displayEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.8),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackBanner(ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.secondary, colorScheme.primaryContainer],
        ),
      ),
    );
  }
}
