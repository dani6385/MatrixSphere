import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

enum HomeNavSection {
  home,
  systems,
  analytics,
  transactions,
  attendance,
  messages,
  notifications,
  profile,
  companyProfile,
  workList,
}

class HomeMainDrawer extends StatefulWidget {
  final HomeNavSection activeSection;
  final ValueChanged<HomeNavSection> onSelectSection;
  final VoidCallback? onLogout;
  final VoidCallback? onOpenCompanyProfile;

  // Parameter opsional Company Profile (jika kosong, otomatis baca dari RTDB)
  final String? companyName;
  final String? companyTagline;
  final String? logoPhotoUrl;
  final String? bannerUrl;
  final String companyPath;
  final String? shopId;
  final bool isMatrixWorker;
  final VoidCallback? onOpenManagement;
  final bool showManagementMenu;

  const HomeMainDrawer({
    super.key,
    this.activeSection = HomeNavSection.home,
    this.onSelectSection = _defaultSelectSection,
    this.onLogout,
    this.onOpenCompanyProfile,
    this.companyName,
    this.companyTagline,
    this.logoPhotoUrl,
    this.bannerUrl,
    this.companyPath = 'matrix/company_profile',
    this.shopId,
    this.isMatrixWorker = false,
    this.onOpenManagement,
    this.showManagementMenu = true,
  });

  static void _defaultSelectSection(HomeNavSection _) {}

  @override
  State<HomeMainDrawer> createState() => _HomeMainDrawerState();
}

class _HomeMainDrawerState extends State<HomeMainDrawer> {
  String? _rtdbName;
  String? _rtdbTagline;
  String? _rtdbLogoUrl;
  String? _rtdbBannerUrl;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCompanyProfile());
  }

  List<String> _buildCompanyPaths() {
    final paths = <String>[];
    final normalizedShopId = (widget.shopId ?? matrixSessionAuth.shopId ?? '')
        .trim();
    final customPath = widget.companyPath.trim();

    if (customPath.isNotEmpty && customPath != 'company_profile') {
      paths.add(customPath);
    }

    if (normalizedShopId.isNotEmpty && !widget.isMatrixWorker) {
      paths.add('seller/$normalizedShopId/company_profile');
      paths.add('matrix/company_profile');
    } else if (widget.isMatrixWorker) {
      paths.add('matrix/company_profile');
      if (normalizedShopId.isNotEmpty) {
        paths.add('seller/$normalizedShopId/company_profile');
      }
    } else {
      paths.add('matrix/company_profile');
    }

    paths.add('company_profile');
    return paths.toSet().toList();
  }

  Future<void> _loadCompanyProfile() async {
    Map<dynamic, dynamic>? raw;
    Object? lastError;
    StackTrace? lastStack;

    for (final path in _buildCompanyPaths()) {
      try {
        final candidate = await rtdbService.getMap(path);
        if (candidate != null && candidate.isNotEmpty) {
          raw = candidate;
          break;
        }
      } catch (e, st) {
        lastError = e;
        lastStack = st;
      }
    }

    if (raw == null) {
      if (lastError != null) {
        unawaited(
          UnifiedService.instance
              .recordLog(
                app: MatrixAppSource.matrixSphere,
                level: TelemetryLogLevel.warning,
                message: 'Gagal memuat company profile multi-path: $lastError',
                error: lastError,
                stackTrace: lastStack,
              )
              .catchError((_) {}),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _rtdbName = (raw!['name'] ?? raw['companyName'] ?? raw['displayName'])
          ?.toString()
          .trim();
      _rtdbTagline = (raw['tagline'] ?? raw['subtitle'] ?? raw['address'])
          ?.toString()
          .trim();
      _rtdbLogoUrl =
          (raw['logoPhotoUrl'] ??
                  raw['logoUrl'] ??
                  raw['logo_url'] ??
                  raw['photoUrl'] ??
                  raw['photo_url'])
              ?.toString()
              .trim();
      _rtdbBannerUrl =
          (raw['bannerUrl'] ??
                  raw['banner_url'] ??
                  raw['coverUrl'] ??
                  raw['cover_url'])
              ?.toString()
              .trim();
    });
  }

  String? _firstNonEmpty(List<String?> items) {
    for (final item in items) {
      if (item != null && item.trim().isNotEmpty) return item.trim();
    }
    return null;
  }

  void _handleOpenCompanyProfile(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.pop();

    if (widget.onOpenCompanyProfile != null) {
      widget.onOpenCompanyProfile!();
      return;
    }

    AppNavigation.pushToCompanyProfile(context);
  }

  void _handleOpenManagement(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.pop();

    if (widget.onOpenManagement != null) {
      widget.onOpenManagement!();
      return;
    }

    unawaited(AppNavigation.pushToUserManagement<void>(context));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bannerUrl = _firstNonEmpty([widget.bannerUrl, _rtdbBannerUrl]);
    final logoUrl = _firstNonEmpty([widget.logoPhotoUrl, _rtdbLogoUrl]);
    final companyName =
        _firstNonEmpty([widget.companyName, _rtdbName]) ?? 'Matrix Sphere';
    final tagline =
        _firstNonEmpty([widget.companyTagline, _rtdbTagline]) ??
        'Profil Perusahaan • Ketuk untuk buka';

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Material(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _handleOpenCompanyProfile(context),
                  child: SizedBox(
                    height: 168,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                colorScheme.primary,
                                colorScheme.primaryContainer,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: bannerUrl != null
                              ? Image.network(
                                  bannerUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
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
                                  color: colorScheme.surface,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.2,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: logoUrl != null
                                    ? Image.network(
                                        logoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _logoFallback(colorScheme),
                                      )
                                    : _logoFallback(colorScheme),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                companyName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                tagline,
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
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (widget.showManagementMenu)
                    _buildTile(
                      context: context,
                      section: HomeNavSection.workList,
                      icon: Icons.manage_accounts_rounded,
                      label: 'Management & Approval',
                      onTap: () => _handleOpenManagement(context),
                    ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.home,
                    icon: Icons.home_rounded,
                    label: 'Home',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.systems,
                    icon: Icons.admin_panel_settings_rounded,
                    label: 'Systems',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.analytics,
                    icon: Icons.bar_chart_rounded,
                    label: 'Analytics & Summary',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.transactions,
                    icon: Icons.monitor_heart_outlined,
                    label: 'Monitor & Transactions',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.attendance,
                    icon: Icons.fingerprint_rounded,
                    label: 'Attendance',
                  ),
                  const Divider(height: 20),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.messages,
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Messages',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.notifications,
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.profile,
                    icon: Icons.person_outline_rounded,
                    label: 'User Profile',
                  ),
                  _buildTile(
                    context: context,
                    section: HomeNavSection.companyProfile,
                    icon: Icons.apartment_rounded,
                    label: 'Company Profile',
                  ),
                ],
              ),
            ),
            if (widget.onLogout != null) ...[
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: colorScheme.error),
                title: Text(
                  'Keluar',
                  style: TextStyle(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onLogout!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _logoFallback(ColorScheme colorScheme) {
    return Icon(Icons.hub_rounded, color: colorScheme.primary, size: 28);
  }

  Widget _buildTile({
    required BuildContext context,
    required HomeNavSection section,
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    final isSelected = widget.activeSection == section;
    return ListTile(
      selected: isSelected,
      leading: Icon(icon),
      title: Text(label),
      onTap:
          onTap ??
          () {
            Navigator.of(context).pop();
            widget.onSelectSection(section);
          },
    );
  }
}
