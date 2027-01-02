import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:shared_services/shared_services.dart';

class HomeMainDrawer extends StatefulWidget {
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

  @override
  State<HomeMainDrawer> createState() => _HomeMainDrawerState();
}

class _HomeMainDrawerState extends State<HomeMainDrawer> {
  String? _rtdbName;
  String? _rtdbTagline;
  String? _rtdbLogoUrl;
  String? _rtdbBannerUrl;

  bool _isMatrixWorker = false;
  String? _sellerShopId;

  @override
  void initState() {
    super.initState();
    _isMatrixWorker = widget.isMatrixWorker;
    unawaited(_loadCompanyProfile());
    unawaited(_loadAttendanceAccess());
  }

  Future<void> _loadAttendanceAccess() async {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isMatrixWorker = widget.isMatrixWorker;
        _sellerShopId = null;
      });
      return;
    }

    try {
      final access = await rtdbService.getMap('uid_access/$uid');
      final isMatrix =
          widget.isMatrixWorker || access?['matrixActive'] == true;

      String? firstShopFromMap(Object? raw) {
        if (raw is! Map) return null;
        for (final entry in raw.entries) {
          if (entry.value == true || entry.value is Map) {
            final key = entry.key.toString().trim();
            if (key.isNotEmpty) return key;
          }
        }
        return null;
      }

      final resolvedShopId = _firstNonEmpty([
        access?['primaryShopId']?.toString(),
        firstShopFromMap(access?['ownedShops']),
        firstShopFromMap(access?['sellerShops']),
        widget.shopId,
        matrixSessionAuth.shopId,
      ]);

      if (!mounted) return;
      setState(() {
        _isMatrixWorker = isMatrix;
        _sellerShopId = resolvedShopId;
      });
    } catch (_) {
      // Fail-closed: sembunyikan menu absensi bila akses tidak dapat diverifikasi.
      if (!mounted) return;
      setState(() {
        _isMatrixWorker = widget.isMatrixWorker;
        _sellerShopId = null;
      });
    }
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
      paths.add('shopId/$normalizedShopId/company_profile');
      paths.add('matrix/company_profile');
    } else if (widget.isMatrixWorker) {
      paths.add('matrix/company_profile');
      if (normalizedShopId.isNotEmpty) {
        paths.add('shopId/$normalizedShopId/company_profile');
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

  void _closeAndRun(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  void _handleOpenManagement(BuildContext context) {
    _closeAndRun(context, () {
      if (widget.onOpenManagement != null) {
        widget.onOpenManagement!();
        return;
      }
      unawaited(AppNavigation.pushToManagementUser<void>(context));
    });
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
                  onTap: () {
                    if (widget.onOpenCompanyProfile != null) {
                      Navigator.of(context).pop();
                      widget.onOpenCompanyProfile!();
                      return;
                    }
                    Navigator.of(context).pop();
                    unawaited(
                      AppNavigation.pushToCompanyProfile<void>(
                        context,
                        readOnly: true,
                      ),
                    );
                  },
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
                  const _SectionTitle(title: 'Perusahaan Matrix Sphere'),
                  if (widget.showManagementMenu) ...[
                    FutureBuilder<bool>(
                      future: Future.wait<bool>([
                        hasDivisionAccess(DivisionAccess.userManagement),
                        hasDivisionAccess(DivisionAccess.approval),
                      ]).then((results) => results.any((ok) => ok)),
                      builder: (context, snapshot) {
                        final canManage = snapshot.data ?? false;
                        if (!canManage) return const SizedBox.shrink();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.badge_outlined),
                              title: const Text('Daftar Pekerja & Management'),
                              subtitle: const Text(
                                'Scan QR tambah pekerja & daftar staf',
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                              ),
                              onTap: () => _handleOpenManagement(context),
                            ),
                            ListTile(
                              dense: true,
                              leading: const Icon(
                                Icons.manage_accounts_outlined,
                              ),
                              title: const Text('Kelola Akses & Role (UID)'),
                              subtitle: const Text(
                                'Atur divisi, seller & hak akses pengguna',
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                              ),
                              onTap: () => _closeAndRun(
                                context,
                                () => AppNavigation.pushToManagement(context),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                  const Divider(height: 20, indent: 16, endIndent: 16),
                  const _SectionTitle(title: 'Operasional'),
                  if (_isMatrixWorker ||
                      (_sellerShopId != null && _sellerShopId!.isNotEmpty))
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.history_rounded),
                      title: const Text('Riwayat Kehadiran'),
                      subtitle: Text(
                        _isMatrixWorker
                            ? 'Absensi Matrix Sphere'
                            : 'Absensi Toko ($_sellerShopId)',
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                      ),
                      onTap: () => _closeAndRun(context, () {
                        if (_isMatrixWorker) {
                          unawaited(
                            context.push(
                              '${AppRoutes.attendanceHistory}?scope=matrix',
                            ),
                          );
                        } else {
                          unawaited(
                            context.push(
                              '${AppRoutes.attendanceHistory}?scope=seller&shopId=${Uri.encodeQueryComponent(_sellerShopId!)}',
                            ),
                          );
                        }
                      }),
                    ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('Pengaturan Aplikasi'),
                    subtitle: const Text('Tema, notifikasi & preferensi'),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => _closeAndRun(
                      context,
                      () => AppNavigation.pushToSettings(context),
                    ),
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
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
