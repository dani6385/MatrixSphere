import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/features/company/company_profile_screen.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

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

class HomeMainDrawer extends StatefulWidget {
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

  @override
  State<HomeMainDrawer> createState() => _HomeMainDrawerState();
}

class _HomeMainDrawerState extends State<HomeMainDrawer> {
  static const String _matrixCompanyPath = 'matrix/company_profile';

  Map<String, dynamic>? _matrixCompanyProfile;
  Map<String, dynamic>? _sellerCompanyProfile;
  String? _loadedSellerShopId;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCompanyProfiles());
    SellerRoleGuard.instance.addListener(_handleGuardChanged);
  }

  @override
  void dispose() {
    SellerRoleGuard.instance.removeListener(_handleGuardChanged);
    super.dispose();
  }

  void _handleGuardChanged() {
    if (!mounted) return;
    final shopId = SellerRoleGuard.instance.session.shopId?.trim();
    if (shopId != _loadedSellerShopId) {
      unawaited(_loadCompanyProfiles());
    }
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    if (Firebase.apps.isEmpty) return null;
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadCompanyProfiles() async {
    final session = SellerRoleGuard.instance.session;
    final shopId = session.canAccessSellerSphere
        ? session.shopId?.trim()
        : null;

    final matrixProfile = await _safeGetMap(_matrixCompanyPath);
    Map<String, dynamic>? sellerProfile;
    if (shopId != null && shopId.isNotEmpty) {
      sellerProfile = await _safeGetMap('seller/$shopId/company_profile');
    }

    if (!mounted) return;
    setState(() {
      _matrixCompanyProfile = matrixProfile;
      _sellerCompanyProfile = sellerProfile;
      _loadedSellerShopId = shopId;
    });
  }

  String? _readNonEmpty(Object? raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    return text.isEmpty ? null : text;
  }

  SellerCompanyInfo _buildMatrixDefaultInfo() {
    return SellerCompanyInfo(
      companyName:
          _readNonEmpty(_matrixCompanyProfile?['name']) ?? 'Matrix Sphere',
      roleLabel:
          _readNonEmpty(_matrixCompanyProfile?['industry']) ??
          'Official Company Profile',
      logoUrl:
          _readNonEmpty(_matrixCompanyProfile?['logoUrl']) ??
          _readNonEmpty(_matrixCompanyProfile?['logoPhotoUrl']),
      bannerUrl: _readNonEmpty(_matrixCompanyProfile?['bannerUrl']),
    );
  }

  SellerCompanyInfo? _resolveSellerInfo(SellerRoleSession session) {
    if (widget.sellerCompany != null &&
        widget.currentUid != null &&
        widget.currentUid!.isNotEmpty) {
      return widget.sellerCompany;
    }

    if (!session.canAccessSellerSphere || !session.hasValidShopId) {
      return null;
    }

    final shopId = session.shopId!;
    return SellerCompanyInfo(
      companyName:
          _readNonEmpty(_sellerCompanyProfile?['name']) ??
          _readNonEmpty(_sellerCompanyProfile?['companyName']) ??
          _readNonEmpty(session.sellerCompanyName) ??
          'Toko $shopId',
      roleLabel: _readNonEmpty(session.sellerRoleLabel) ?? 'Seller',
      storeCode: _readNonEmpty(session.sellerStoreCode) ?? shopId,
      logoUrl:
          _readNonEmpty(_sellerCompanyProfile?['logoUrl']) ??
          _readNonEmpty(session.brandLogoUrl),
      bannerUrl:
          _readNonEmpty(_sellerCompanyProfile?['bannerUrl']) ??
          _readNonEmpty(session.brandBannerUrl),
    );
  }

  void _closeAndRun(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  void _openCompanyProfile(
    BuildContext context, {
    required bool isSellerStaff,
    required SellerRoleSession session,
  }) {
    final navigator = Navigator.of(context);
    navigator.pop();

    if (widget.onOpenCompanyProfile != null) {
      widget.onOpenCompanyProfile!();
      return;
    }

    // Jika berstatus guest / belum menjadi seller resmi,
    // default selalu diarahkan ke profil perusahaan Matrix Sphere.
    if (!isSellerStaff || !session.hasValidShopId) {
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const CompanyProfileScreen(
            companyPath: _matrixCompanyPath,
            appSource: MatrixAppSource.matrixSphere,
            canEdit: false,
          ),
        ),
      );
      return;
    }

    final shopId = session.shopId!;
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CompanyProfileScreen(
          companyPath: 'seller/$shopId/company_profile',
          shopId: shopId,
          appSource: MatrixAppSource.sellerSphere,
          canEdit: session.isSellerStaff,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListenableBuilder(
        listenable: SellerRoleGuard.instance,
        builder: (context, _) {
          final session = SellerRoleGuard.instance.session;
          final resolvedSeller = _resolveSellerInfo(session);
          final isSellerStaff = resolvedSeller != null;
          final displayCompany = resolvedSeller ?? _buildMatrixDefaultInfo();

          return Column(
            children: [
              _CompanyDrawerHeader(
                isSellerStaff: isSellerStaff,
                companyInfo: displayCompany,
                onProfileTap: () => _openCompanyProfile(
                  context,
                  isSellerStaff: isSellerStaff,
                  session: session,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _SectionTitle(
                      title: isSellerStaff
                          ? 'Perusahaan Seller'
                          : 'Matrix Sphere (Default)',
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
                            ? displayCompany.companyName
                            : '${displayCompany.companyName} • Default Guest',
                      ),
                      onTap: () => _openCompanyProfile(
                        context,
                        isSellerStaff: isSellerStaff,
                        session: session,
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
                          if (widget.onOpenSellerSphere != null) {
                            widget.onOpenSellerSphere!();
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
                          () => context.push(AppRoutes.shopRegistration),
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
                    if (isSellerStaff && widget.onLogout != null) ...[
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
                        onTap: () => _closeAndRun(context, widget.onLogout!),
                      ),
                    ],
                  ],
                ),
              ),
              _MainDrawerFooter(
                appVersion: widget.appVersion,
                modeLabel: isSellerStaff
                    ? 'Seller Staff Context'
                    : 'Guest • Matrix Sphere',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CompanyDrawerHeader extends StatelessWidget {
  const _CompanyDrawerHeader({
    required this.isSellerStaff,
    required this.companyInfo,
    required this.onProfileTap,
  });

  final bool isSellerStaff;
  final SellerCompanyInfo companyInfo;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = companyInfo.companyName;
    final badge = companyInfo.storeCode != null
        ? '${companyInfo.roleLabel} • ${companyInfo.storeCode}'
        : companyInfo.roleLabel;

    final bannerUrl = companyInfo.bannerUrl?.trim();
    final logoUrl = companyInfo.logoUrl?.trim();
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
