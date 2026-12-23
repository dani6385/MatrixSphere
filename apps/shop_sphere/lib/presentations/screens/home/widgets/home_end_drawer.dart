import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeEndDrawer extends StatelessWidget {
  const HomeEndDrawer({
    super.key,
    required this.userName,
    required this.memberTier,
    this.avatarUrl,
    this.walletBalance = 'Rp 0',
    this.coins = 0,
    this.pendingOrdersCount = 0,
    this.appVersion = 'v1.0.0',
    this.onLogout,
  });

  final String userName;
  final String memberTier;
  final String? avatarUrl;
  final String walletBalance;
  final int coins;
  final int pendingOrdersCount;
  final String appVersion;
  final VoidCallback? onLogout;

  void _navigateTo(BuildContext context, String route) {
    Navigator.of(context).pop(); // Tutup drawer terlebih dahulu
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // 1. Header Profil & Ringkasan Saldo
          _DrawerUserHeader(
            userName: userName,
            memberTier: memberTier,
            avatarUrl: avatarUrl,
            walletBalance: walletBalance,
            coins: coins,
            onEditProfile: () => _navigateTo(context, '/profile/edit'),
            onWalletTap: () => _navigateTo(context, '/wallet'),
          ),

          // 2. Daftar Menu Utama (Scrollable)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                const _DrawerSectionLabel(title: 'Belanja & Promo'),
                _DrawerMenuTile(
                  icon: Icons.grid_view_rounded,
                  title: 'Semua Kategori',
                  onTap: () => _navigateTo(context, '/categories'),
                ),
                _DrawerMenuTile(
                  icon: Icons.local_fire_department_rounded,
                  title: 'Flash Sale & Promo',
                  iconColor: Colors.orange,
                  onTap: () => _navigateTo(context, '/promos'),
                ),
                _DrawerMenuTile(
                  icon: Icons.storefront_rounded,
                  title: 'Toko yang Diikuti',
                  onTap: () => _navigateTo(context, '/following-stores'),
                ),
                _DrawerMenuTile(
                  icon: Icons.favorite_border_rounded,
                  title: 'Wishlist / Favorit',
                  onTap: () => _navigateTo(context, '/wishlist'),
                ),
                _DrawerMenuTile(
                  icon: Icons.history_rounded,
                  title: 'Terakhir Dilihat',
                  onTap: () => _navigateTo(context, '/recently-viewed'),
                ),

                const Divider(height: 16, indent: 16, endIndent: 16),

                const _DrawerSectionLabel(title: 'Transaksi & Pengiriman'),
                _DrawerMenuTile(
                  icon: Icons.receipt_long_rounded,
                  title: 'Pesanan Saya',
                  badgeCount: pendingOrdersCount,
                  onTap: () => _navigateTo(context, '/orders'),
                ),
                _DrawerMenuTile(
                  icon: Icons.location_on_outlined,
                  title: 'Daftar Alamat',
                  onTap: () => _navigateTo(context, '/addresses'),
                ),
                _DrawerMenuTile(
                  icon: Icons.rate_review_outlined,
                  title: 'Riwayat Ulasan',
                  onTap: () => _navigateTo(context, '/reviews'),
                ),

                const Divider(height: 16, indent: 16, endIndent: 16),

                const _DrawerSectionLabel(title: 'Bantuan & Komplain'),
                _DrawerMenuTile(
                  icon: Icons.support_agent_rounded,
                  title: 'Pusat Resolusi / Komplain',
                  onTap: () => _navigateTo(context, '/resolution-center'),
                ),
                _DrawerMenuTile(
                  icon: Icons.help_outline_rounded,
                  title: 'Pusat Bantuan (FAQ)',
                  onTap: () => _navigateTo(context, '/help'),
                ),

                const Divider(height: 16, indent: 16, endIndent: 16),

                _DrawerMenuTile(
                  icon: Icons.settings_outlined,
                  title: 'Pengaturan Aplikasi',
                  onTap: () => _navigateTo(context, '/settings'),
                ),
                _DrawerMenuTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang Shop Sphere',
                  onTap: () => _navigateTo(context, '/about'),
                ),
              ],
            ),
          ),

          // 3. Footer (Logout & Versi Aplikasi)
          _DrawerFooter(
            appVersion: appVersion,
            errorColor: colorScheme.error,
            onLogoutTap: () => _showLogoutDialog(context),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses pesanan dan keranjang Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop(); // Tutup dialog
              Navigator.of(context).pop(); // Tutup drawer
              if (onLogout != null) {
                onLogout!();
              } else {
                context.go('/login');
              }
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-WIDGET: Header Drawer
// ---------------------------------------------------------------------------
class _DrawerUserHeader extends StatelessWidget {
  const _DrawerUserHeader({
    required this.userName,
    required this.memberTier,
    this.avatarUrl,
    required this.walletBalance,
    required this.coins,
    required this.onEditProfile,
    required this.onWalletTap,
  });

  final String userName;
  final String memberTier;
  final String? avatarUrl;
  final String walletBalance;
  final int coins;
  final VoidCallback onEditProfile;
  final VoidCallback onWalletTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.6),
        border: Border(
          bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: colorScheme.primary,
                backgroundImage:
                    avatarUrl != null && avatarUrl!.isNotEmpty
                        ? NetworkImage(avatarUrl!)
                        : null,
                child: (avatarUrl == null || avatarUrl!.isEmpty)
                    ? Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        memberTier,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit Profil',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEditProfile,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Kartu Ringkas Saldo & Koin
          InkWell(
            onTap: onWalletTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        walletBalance,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.monetization_on_outlined,
                        size: 16,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$coins Koin',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-WIDGET: Label Kategori Menu
// ---------------------------------------------------------------------------
class _DrawerSectionLabel extends StatelessWidget {
  const _DrawerSectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: Theme.of(context).hintColor,
            ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-WIDGET: Item Menu Drawer
// ---------------------------------------------------------------------------
class _DrawerMenuTile extends StatelessWidget {
  const _DrawerMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? iconColor;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -1),
      leading: Icon(icon, size: 22, color: iconColor),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      trailing: badgeCount > 0
          ? Badge(
              label: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
            )
          : null,
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// SUB-WIDGET: Footer Drawer
// ---------------------------------------------------------------------------
class _DrawerFooter extends StatelessWidget {
  const _DrawerFooter({
    required this.appVersion,
    required this.errorColor,
    required this.onLogoutTap,
  });

  final String appVersion;
  final Color errorColor;
  final VoidCallback onLogoutTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1),
          ListTile(
            dense: true,
            leading: Icon(Icons.logout_rounded, size: 22, color: errorColor),
            title: Text(
              'Keluar',
              style: TextStyle(
                color: errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: onLogoutTap,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Shop Sphere $appVersion',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
