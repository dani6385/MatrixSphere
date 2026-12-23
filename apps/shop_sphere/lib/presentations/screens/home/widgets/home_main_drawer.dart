import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class SellerCompanyInfo {
  final String companyName;
  final String roleLabel;
  final String? storeCode;
  final String? logoUrl;

  const SellerCompanyInfo({
    required this.companyName,
    required this.roleLabel,
    this.storeCode,
    this.logoUrl,
  });
}

class HomeMainDrawer extends StatelessWidget {
  final String? currentUid;
  final SellerCompanyInfo? sellerCompany;
  final String appVersion;
  final VoidCallback? onOpenSellerSphere;

  const HomeMainDrawer({
    super.key,
    required this.currentUid,
    this.sellerCompany,
    this.appVersion = 'v1.0.0',
    this.onOpenSellerSphere,
  });

  bool get _isSellerStaff =>
      currentUid != null && currentUid!.isNotEmpty && sellerCompany != null;

  void _closeAndRun(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          _CompanyDrawerHeader(
            isSellerStaff: _isSellerStaff,
            sellerCompany: sellerCompany,
            onProfileTap: () => _closeAndRun(
              context,
              () => _isSellerStaff
                  ? AppNavigation.pushToCompanySeller(context)
                  : AppNavigation.pushToCompanyProfile(context),
            ),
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
                  onTap: () => _closeAndRun(
                    context,
                    () => _isSellerStaff
                        ? context.push('/seller-company')
                        : context.push('/company/matrix-sphere'),
                  ),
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
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.menu_open_rounded),
                  title: const Text('Menu Akun & Pesanan'),
                  subtitle: const Text('Buka panel kanan (End Drawer)'),
                  onTap: () {
                    Navigator.of(context).pop();
                    Scaffold.of(context).openEndDrawer();
                  },
                ),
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

    return InkWell(
      onTap: onProfileTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          16,
          MediaQuery.of(context).padding.top + 18,
          16,
          18,
        ),
        color: isSellerStaff
            ? colors.secondaryContainer.withValues(alpha: 0.7)
            : colors.primaryContainer.withValues(alpha: 0.65),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: colors.primary,
              child: Icon(
                isSellerStaff
                    ? Icons.storefront_rounded
                    : Icons.blur_circular_rounded,
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    badge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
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
