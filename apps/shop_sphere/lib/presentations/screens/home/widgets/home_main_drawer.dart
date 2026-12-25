import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shop_sphere/navigations/shop_role_guard.dart';

enum DrawerIdentitySource {
  sellerShop,
  matrixSphere,
  defaultBuyer,
}

class SellerCompanyInfo {
  final String companyName;
  final String roleLabel;
  final String? shopId;
  final String? storeCode;
  final String? logoUrl;
  final String? bannerUrl;

  const SellerCompanyInfo({
    required this.companyName,
    required this.roleLabel,
    this.shopId,
    this.storeCode,
    this.logoUrl,
    this.bannerUrl,
  });
}

class HomeMainDrawer extends StatelessWidget {
  final String? currentUid;
  final SellerCompanyInfo? sellerCompany;
  final String? matrixLogoUrl;
  final String? matrixBannerUrl;
  final String appVersion;
  final VoidCallback? onOpenSellerSphere;
  final VoidCallback? onOpenCompanyProfile;

  const HomeMainDrawer({
    super.key,
    this.currentUid,
    this.sellerCompany,
    this.matrixLogoUrl,
    this.matrixBannerUrl,
    this.appVersion = 'v1.0.0',
    this.onOpenSellerSphere,
    this.onOpenCompanyProfile,
  });

  void _closeAndRun(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  void _openCompanyProfile(
    BuildContext context, {
    required DrawerIdentitySource source,
    String? shopId,
  }) {
    _closeAndRun(context, () {
      if (onOpenCompanyProfile != null) {
        onOpenCompanyProfile!();
      } else if (source == DrawerIdentitySource.sellerShop) {
        if (shopId != null && shopId.trim().isNotEmpty) {
          context.push('/seller-company/$shopId');
        } else {
          context.push('/seller-company');
        }
      } else {
        AppNavigation.pushToCompanyProfile(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ShopRoleGuard.instance,
      builder: (context, _) {
        final session = ShopRoleGuard.instance.session;

        // Prioritaskan UID dari sesi aktif ShopRoleGuard
        final effectiveUid =
            (session.uid != null && session.uid!.trim().isNotEmpty)
                ? session.uid!.trim()
                : currentUid?.trim();

        // Tentukan sumber identitas:
        // 1. Jika UID bekerja pada seller (punya shopId) -> sellerShop
        // 2. Jika UID bekerja pada Matrix -> matrixSphere
        // 3. Selain itu -> defaultBuyer
        final hasValidUid = effectiveUid != null && effectiveUid.isNotEmpty;

        final SellerCompanyInfo? effectiveSellerCompany = session.isSellerStaff
            ? SellerCompanyInfo(
                companyName: (session.sellerCompanyName?.trim().isNotEmpty ??
                        false)
                    ? session.sellerCompanyName!.trim()
                    : 'Toko ${session.shopId ?? ''}'.trim(),
                roleLabel: session.sellerRoleLabel ?? 'Staff Seller',
                shopId: session.shopId,
                storeCode: session.sellerStoreCode,
                logoUrl: session.brandLogoUrl,
                bannerUrl: session.brandBannerUrl,
              )
            : (session.role == ShopAccessRole.buyer || session.isMatrixStaff
                ? null
                : sellerCompany);

        final DrawerIdentitySource identitySource;
        if (hasValidUid && effectiveSellerCompany != null) {
          identitySource = DrawerIdentitySource.sellerShop;
        } else if (hasValidUid && session.isMatrixStaff) {
          identitySource = DrawerIdentitySource.matrixSphere;
        } else {
          identitySource = DrawerIdentitySource.defaultBuyer;
        }

        final isSellerStaff = identitySource == DrawerIdentitySource.sellerShop;
        final isMatrixStaff =
            identitySource == DrawerIdentitySource.matrixSphere;

        final headerTitle = isSellerStaff
            ? effectiveSellerCompany!.companyName
            : 'Matrix Sphere';

        final headerBadge = isSellerStaff
            ? _buildSellerBadge(effectiveSellerCompany!)
            : isMatrixStaff
                ? 'Matrix Staff Context'
                : 'Official Company Profile';

        final headerLogoUrl = isSellerStaff
            ? effectiveSellerCompany!.logoUrl
            : (session.brandLogoUrl ?? matrixLogoUrl);

        final headerBannerUrl = isSellerStaff
            ? effectiveSellerCompany!.bannerUrl
            : (session.brandBannerUrl ?? matrixBannerUrl);

        final footerModeLabel = isSellerStaff
            ? 'Seller Staff Context'
            : isMatrixStaff
                ? 'Matrix Staff'
                : 'Buyer App';

        return Drawer(
          child: Column(
            children: [
              _CompanyDrawerHeader(
                source: identitySource,
                title: headerTitle,
                badge: headerBadge,
                logoUrl: headerLogoUrl,
                bannerUrl: headerBannerUrl,
                onProfileTap: () => _openCompanyProfile(
                  context,
                  source: identitySource,
                  shopId: effectiveSellerCompany?.shopId,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _SectionTitle(
                      title:
                          isSellerStaff ? 'Perusahaan Seller' : 'Matrix Sphere',
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.apartment_rounded),
                      title: Text(
                        isSellerStaff
                            ? 'Profil Company Seller'
                            : 'Profil Matrix Sphere',
                      ),
                      subtitle: Text(
                        isSellerStaff
                            ? effectiveSellerCompany!.companyName
                            : isMatrixStaff
                                ? 'Identitas internal Matrix Sphere'
                                : 'Ekosistem & identitas resmi',
                      ),
                      onTap: () => _openCompanyProfile(
                        context,
                        source: identitySource,
                        shopId: effectiveSellerCompany?.shopId,
                      ),
                    ),
                    if (isSellerStaff)
                      ListTile(
                        dense: true,
                        leading:
                            const Icon(Icons.store_mall_directory_outlined),
                        title: const Text('Akses Portal Seller Sphere'),
                        trailing:
                            const Icon(Icons.open_in_new_rounded, size: 18),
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
                modeLabel: footerModeLabel,
              ),
            ],
          ),
        );
      },
    );
  }

  String _buildSellerBadge(SellerCompanyInfo info) {
    final code = info.storeCode?.trim();
    final shopId = info.shopId?.trim();
    if (code != null && code.isNotEmpty) {
      return '${info.roleLabel} • $code';
    }
    if (shopId != null && shopId.isNotEmpty) {
      return '${info.roleLabel} • $shopId';
    }
    return info.roleLabel;
  }
}

class _CompanyDrawerHeader extends StatelessWidget {
  const _CompanyDrawerHeader({
    required this.source,
    required this.title,
    required this.badge,
    required this.logoUrl,
    required this.bannerUrl,
    required this.onProfileTap,
  });

  final DrawerIdentitySource source;
  final String title;
  final String badge;
  final String? logoUrl;
  final String? bannerUrl;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isSellerStaff = source == DrawerIdentitySource.sellerShop;
    final hasBanner = bannerUrl != null && bannerUrl!.trim().isNotEmpty;
    final hasLogo = logoUrl != null && logoUrl!.trim().isNotEmpty;

    final fallbackColor = isSellerStaff
        ? colors.secondaryContainer.withValues(alpha: 0.7)
        : colors.primaryContainer.withValues(alpha: 0.65);

    final textColor = hasBanner ? Colors.white : colors.onSurface;
    final subtitleColor =
        hasBanner ? Colors.white.withValues(alpha: 0.88) : colors.onSurfaceVariant;

    return InkWell(
      onTap: onProfileTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: fallbackColor,
          image: hasBanner
              ? DecorationImage(
                  image: NetworkImage(bannerUrl!.trim()),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.of(context).padding.top + 18,
            16,
            18,
          ),
          decoration: BoxDecoration(
            gradient: hasBanner
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.68),
                    ],
                  )
                : null,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: colors.primary,
                backgroundImage:
                    hasLogo ? NetworkImage(logoUrl!.trim()) : null,
                onBackgroundImageError: hasLogo ? (_, _) {} : null,
                child: hasLogo
                    ? null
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      badge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: textColor),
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
