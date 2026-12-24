import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class SellerCompanyInfo {
  final String companyName;
  final String roleLabel;
  final String? storeCode;
  final String? logoUrl;
  final String? bannerUrl;

  const SellerCompanyInfo({
    required this.companyName,
    required this.roleLabel,
    this.storeCode,
    this.logoUrl,
    this.bannerUrl,
  });
}

class HomeMainDrawer extends StatelessWidget {
  final String? currentUid;
  final SellerCompanyInfo? sellerCompany;
  final String appVersion;
  final VoidCallback? onOpenSellerSphere;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onLogout;

  const HomeMainDrawer({
    super.key,
    required this.currentUid,
    this.sellerCompany,
    this.appVersion = 'v1.0.0',
    this.onOpenSellerSphere,
    this.onOpenCompanyProfile,
    this.onLogout,
  });

  bool get _isSellerStaff =>
      currentUid != null && currentUid!.isNotEmpty && sellerCompany != null;

  void _closeAndRun(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  void _openCompanyProfile(BuildContext context) {
    _closeAndRun(context, () {
      if (onOpenCompanyProfile != null) {
        onOpenCompanyProfile!();
      } else {
        AppNavigation.pushToCompanyProfile(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          _CompanyDrawerHeader(
            isSellerStaff: _isSellerStaff,
            sellerCompany: sellerCompany,
            onProfileTap: () => _openCompanyProfile(context),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _SectionTitle(
                  title: _isSellerStaff ? 'Perusahaan Seller' : 'Matrix Sphere',
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.apartment_rounded),
                  title: Text(
                    _isSellerStaff
                        ? 'Profil Company Seller'
                        : 'Profil Matrix Sphere',
                  ),
                  subtitle: Text(
                    _isSellerStaff
                        ? sellerCompany!.companyName
                        : 'Ekosistem & identitas resmi',
                  ),
                  onTap: () => _openCompanyProfile(context),
                ),
                if (_isSellerStaff)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.store_mall_directory_outlined),
                    title: const Text('Akses Portal Seller Sphere'),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => _closeAndRun(context, () {
                      if (onOpenSellerSphere != null) {
                        onOpenSellerSphere!();
                      } else {
                        context.push('/seller-portal');
                      }
                    }),
                  )
                else ...[
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.hub_outlined),
                    title: const Text('Ekosistem Aplikasi'),
                    onTap: () => _closeAndRun(
                      context,
                      () => context.push('/company/ecosystem'),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.add_business_outlined),
                    title: const Text('Gabung Jadi Seller'),
                    onTap: () => _closeAndRun(
                      context,
                      () => context.push('/seller/register'),
                    ),
                  ),
                ],
                const Divider(height: 20, indent: 16, endIndent: 16),
                const _SectionTitle(title: 'Legal & Kanal Resmi'),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.verified_user_outlined),
                  title: const Text('Keamanan & Kebijakan'),
                  onTap: () => _closeAndRun(
                    context,
                    () => AppNavigation.pushToAbout(context),
                  ),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.campaign_outlined),
                  title: const Text('Kanal Resmi & Pengumuman'),
                  onTap: () => _closeAndRun(
                    context,
                    () => context.push('/company/channels'),
                  ),
                ),
                const Divider(height: 20, indent: 16, endIndent: 16),
                Builder(
                  builder: (drawerContext) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.menu_open_rounded),
                    title: const Text('Menu Akun & Pesanan'),
                    subtitle: const Text('Buka panel kanan (End Drawer)'),
                    onTap: () {
                      Navigator.of(drawerContext).pop();
                      Scaffold.of(drawerContext).openEndDrawer();
                    },
                  ),
                ),
                if (onLogout != null) ...[
                  const Divider(height: 20, indent: 16, endIndent: 16),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.logout_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      'Keluar Akun',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _closeAndRun(context, onLogout!),
                  ),
                ],
              ],
            ),
          ),
          _MainDrawerFooter(
            appVersion: appVersion,
            modeLabel: _isSellerStaff ? 'Seller Staff Context' : 'Buyer App',
          ),
        ],
      ),
    );
  }
}

class _CompanyDrawerHeader extends StatelessWidget {
  const _CompanyDrawerHeader({
    required this.isSellerStaff,
    required this.sellerCompany,
    required this.onProfileTap,
  });

  final bool isSellerStaff;
  final SellerCompanyInfo? sellerCompany;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = isSellerStaff ? sellerCompany!.companyName : 'Matrix Sphere';
    final badge = isSellerStaff
        ? (sellerCompany!.storeCode != null
              ? '${sellerCompany!.roleLabel} • ${sellerCompany!.storeCode}'
              : sellerCompany!.roleLabel)
        : 'Official Company Profile';

    final bannerUrl = isSellerStaff ? sellerCompany!.bannerUrl?.trim() : null;
    final logoUrl = isSellerStaff ? sellerCompany!.logoUrl?.trim() : null;
    final hasBanner = bannerUrl != null && bannerUrl.isNotEmpty;
    final hasLogo = logoUrl != null && logoUrl.isNotEmpty;

    final fallbackColor = isSellerStaff
        ? colors.secondaryContainer.withValues(alpha: 0.85)
        : colors.primaryContainer.withValues(alpha: 0.85);

    return Material(
      color: fallbackColor,
      child: InkWell(
        onTap: onProfileTap,
        child: SizedBox(
          width: double.infinity,
          height: 148 + MediaQuery.of(context).padding.top,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasBanner)
                Image.network(
                  bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => ColoredBox(color: fallbackColor),
                )
              else
                ColoredBox(color: fallbackColor),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: hasBanner ? 0.25 : 0.05),
                      Colors.black.withValues(alpha: hasBanner ? 0.72 : 0.22),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 18,
                  16,
                  18,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.primary,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: hasLogo
                          ? Image.network(
                              logoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                isSellerStaff
                                    ? Icons.storefront_rounded
                                    : Icons.blur_circular_rounded,
                                color: colors.onPrimary,
                              ),
                            )
                          : Icon(
                              isSellerStaff
                                  ? Icons.storefront_rounded
                                  : Icons.blur_circular_rounded,
                              color: colors.onPrimary,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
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

class _MainDrawerFooter extends StatelessWidget {
  const _MainDrawerFooter({required this.appVersion, required this.modeLabel});

  final String appVersion;
  final String modeLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              modeLabel,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              appVersion,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
