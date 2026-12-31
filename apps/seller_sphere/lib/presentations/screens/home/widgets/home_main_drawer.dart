import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/features/company/company_profile_screen.dart';
import 'package:seller_sphere/navigations/division_access.dart';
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

  Future<Map<String, dynamic>?> _loadFirstAvailableMap(
    List<String> paths, {
    required MatrixAppSource appSource,
  }) async {
    if (Firebase.apps.isEmpty) return null;
    Object? lastError;
    StackTrace? lastStack;

    for (final path in paths.toSet()) {
      try {
        final candidate = await rtdbService.getMap(path);
        if (candidate != null && candidate.isNotEmpty) {
          return candidate;
        }
      } catch (e, st) {
        lastError = e;
        lastStack = st;
      }
    }

    if (lastError != null) {
      unawaited(
        UnifiedService.instance
            .recordLog(
              app: appSource,
              level: TelemetryLogLevel.warning,
              message: 'Gagal memuat company profile multi-path: $lastError',
              error: lastError,
              stackTrace: lastStack,
            )
            .catchError((_) {}),
      );
    }
    return null;
  }

  Future<void> _loadCompanyProfiles() async {
    final session = SellerRoleGuard.instance.session;
    final shopId = session.canAccessSellerSphere
        ? session.shopId?.trim()
        : null;

    final matrixProfile = await _loadFirstAvailableMap(
      const [_matrixCompanyPath, 'company_profile'],
      appSource: MatrixAppSource.sellerSphere,
    );

    Map<String, dynamic>? sellerProfile;
    if (shopId != null && shopId.isNotEmpty) {
      sellerProfile = await _loadFirstAvailableMap(
        [
          'shopId/$shopId/company_profile',
          _matrixCompanyPath,
          'company_profile',
        ],
        appSource: MatrixAppSource.sellerSphere,
      );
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

  String? _readProfileName(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    return _readNonEmpty(
      raw['name'] ?? raw['companyName'] ?? raw['displayName'],
    );
  }

  String? _readProfileTagline(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    return _readNonEmpty(
      raw['tagline'] ?? raw['subtitle'] ?? raw['industry'] ?? raw['address'],
    );
  }

  String? _readProfileLogoUrl(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    return _readNonEmpty(
      raw['logoPhotoUrl'] ??
          raw['logoUrl'] ??
          raw['logo_url'] ??
          raw['photoUrl'] ??
          raw['photo_url'],
    );
  }

  String? _readProfileBannerUrl(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    return _readNonEmpty(
      raw['bannerUrl'] ??
          raw['banner_url'] ??
          raw['coverUrl'] ??
          raw['cover_url'],
    );
  }

  SellerCompanyInfo _buildMatrixDefaultInfo() {
    return SellerCompanyInfo(
      companyName: _readProfileName(_matrixCompanyProfile) ?? 'Matrix Sphere',
      roleLabel:
          _readProfileTagline(_matrixCompanyProfile) ??
          'Official Company Profile',
      logoUrl: _readProfileLogoUrl(_matrixCompanyProfile),
      bannerUrl: _readProfileBannerUrl(_matrixCompanyProfile),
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
          _readProfileName(_sellerCompanyProfile) ??
          _readNonEmpty(session.sellerCompanyName) ??
          'Toko $shopId',
      roleLabel:
          _readNonEmpty(session.sellerRoleLabel) ??
          _readProfileTagline(_sellerCompanyProfile) ??
          'Seller',
      storeCode: _readNonEmpty(session.sellerStoreCode) ?? shopId,
      logoUrl:
          _readProfileLogoUrl(_sellerCompanyProfile) ??
          _readNonEmpty(session.brandLogoUrl),
      bannerUrl:
          _readProfileBannerUrl(_sellerCompanyProfile) ??
          _readNonEmpty(session.brandBannerUrl),
    );
  }

  void _closeAndRun(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  void _handleOpenManagement(BuildContext context) {
    _closeAndRun(context, () {
      unawaited(AppNavigation.pushToManagement<void>(context));
    });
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

    // Jika belum menjadi seller resmi, tampilkan profil perusahaan Matrix Sphere.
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
          companyPath: 'shopId/$shopId/company_profile',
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
                            : displayCompany.companyName,
                      ),
                      onTap: () => _openCompanyProfile(
                        context,
                        isSellerStaff: isSellerStaff,
                        session: session,
                      ),
                    ),
                    if (isSellerStaff) ...[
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
                      ),
                      if (session.hasAnyDivision(const [
                        SellerDivisionAccess.staffManage,
                        SellerDivisionAccess.manager,
                        SellerDivisionAccess.owner,
                      ])) ...[
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('Daftar Pekerja'),
                          subtitle: const Text(
                            'Lihat daftar pekerja toko & scan QR tambah staf',
                          ),
                          trailing:
                              const Icon(Icons.chevron_right_rounded, size: 18),
                          onTap: () => _closeAndRun(
                            context,
                            () => AppNavigation.pushToManagementUser(context),
                          ),
                        ),
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.manage_accounts_outlined),
                          title: const Text('Kelola Akses & Divisi (UID)'),
                          subtitle: const Text(
                            'Buka form detail & divisi untuk 1 UID',
                          ),
                          trailing:
                              const Icon(Icons.chevron_right_rounded, size: 18),
                          onTap: () => _handleOpenManagement(context),
                        ),
                      ],
                    ]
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
                    : 'Matrix Sphere',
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

    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.of(context).padding.top + 12,
        12,
        4,
      ),
      child: Material(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onProfileTap,
          child: SizedBox(
            height: 168,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isSellerStaff
                          ? [colors.secondary, colors.secondaryContainer]
                          : [colors.primary, colors.primaryContainer],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: hasBanner
                      ? Image.network(
                          bannerUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        )
                      : null,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.16),
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.surface,
                          border: Border.all(
                            color: Colors.white,
                            width: 2.2,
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
                                      : Icons.hub_rounded,
                                  color: colors.primary,
                                  size: 28,
                                ),
                              )
                            : Icon(
                                isSellerStaff
                                    ? Icons.storefront_rounded
                                    : Icons.hub_rounded,
                                color: colors.primary,
                                size: 28,
                              ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
