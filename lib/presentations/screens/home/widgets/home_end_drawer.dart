import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

class HomeEndFilterResult {
  final String category;
  final bool showMetricsSummary;

  const HomeEndFilterResult({
    required this.category,
    required this.showMetricsSummary,
  });
}

class HomeEndDrawer extends StatefulWidget {
  final String initialCategory;
  final bool initialShowMetrics;
  final ValueChanged<HomeEndFilterResult>? onApplyFilter;

  final String? displayName;
  final String? email;
  final String? role;
  final String? photoUrl;
  final String? bannerUrl;
  final String usersPath;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpensettings;
  final Future<void> Function()? onLogout;

  const HomeEndDrawer({
    super.key,
    this.initialCategory = 'Semua',
    this.initialShowMetrics = true,
    this.onApplyFilter,
    this.displayName,
    this.email,
    this.role,
    this.photoUrl,
    this.bannerUrl,
    this.usersPath = 'users',
    this.onOpenProfile,
    this.onOpensettings,
    this.onLogout,
  });

  @override
  State<HomeEndDrawer> createState() => _HomeEndDrawerState();
}

class _HomeEndDrawerState extends State<HomeEndDrawer> {
  static const List<String> _categories = ['Semua', 'Operasional', 'Ekosistem'];

  late String _category;
  late bool _showMetrics;
  bool _isLoggingOut = false;

  String? _rtdbName;
  String? _rtdbEmail;
  String? _rtdbRole;
  String? _rtdbPhotoUrl;
  String? _rtdbBannerUrl;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _showMetrics = widget.initialShowMetrics;
    _loadProfileFromRtdb();
  }

  Future<void> _loadProfileFromRtdb() async {
    final user = FirebaseAuth.instance.currentUser;
    final uid = (user?.uid ?? rtdbService.currentUid ?? '').trim();
    if (uid.isEmpty) return;

    try {
      final raw = await rtdbService.getMap('${widget.usersPath}/$uid');
      if (raw == null || !mounted) return;

      setState(() {
        _rtdbName = (raw['displayName'] ?? raw['display_name'])
            ?.toString()
            .trim();
        _rtdbEmail = raw['email']?.toString().trim();
        _rtdbRole = raw['role']?.toString().trim();
        _rtdbPhotoUrl = (raw['photoUrl'] ?? raw['photo_url'])
            ?.toString()
            .trim();
        _rtdbBannerUrl = (raw['bannerUrl'] ?? raw['banner_url'])
            ?.toString()
            .trim();
      });
    } catch (_) {}
  }

  void _handleOpenProfile() {
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.pop();

    if (widget.onOpenProfile != null) {
      widget.onOpenProfile!();
      return;
    }
    AppNavigation.pushToUserProfile(context);
  }

  String? _firstNonEmpty(List<String?> candidates) {
    for (final item in candidates) {
      if (item != null && item.trim().isNotEmpty) return item.trim();
    }
    return null;
  }

  void _handleOpenSettings() {
    final navigator = Navigator.of(context);
    navigator.pop();

    if (widget.onOpensettings != null) {
      widget.onOpensettings!();
      return;
    }
    unawaited(AppNavigation.pushToSettings<void>(context));
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Sesi Anda akan diakhiri dan Anda perlu masuk kembali untuk mengakses Matrix Sphere.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);

    try {
      if (widget.onLogout != null) {
        await widget.onLogout!();
      } else {
        await FirebaseAuth.instance.signOut();
      }

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      final rootContext = rootNavigatorKey.currentContext;
      if (rootContext != null && rootContext.mounted) {
        AppNavigation.goToLogin(rootContext);
      } else {
        appRouter.go(AppRoutes.login);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal logout: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authUser = FirebaseAuth.instance.currentUser;

    final bannerUrl = _firstNonEmpty([widget.bannerUrl, _rtdbBannerUrl]);
    final photoUrl = _firstNonEmpty([
      widget.photoUrl,
      _rtdbPhotoUrl,
      authUser?.photoURL,
    ]);
    final displayName =
        _firstNonEmpty([
          widget.displayName,
          _rtdbName,
          authUser?.displayName,
        ]) ??
        'Pengguna Matrix Sphere';
    final role = _firstNonEmpty([widget.role, _rtdbRole]) ?? 'Member';
    final email =
        _firstNonEmpty([widget.email, _rtdbEmail, authUser?.email]) ?? '';

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Material(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _handleOpenProfile,
                  child: SizedBox(
                    height: 152,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                colorScheme.primary,
                                colorScheme.tertiary,
                              ],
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
                                Colors.black.withValues(alpha: 0.14),
                                Colors.black.withValues(alpha: 0.70),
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
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colorScheme.primaryContainer,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.2,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: photoUrl != null
                                    ? Image.network(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _avatarFallback(colorScheme),
                                      )
                                    : _avatarFallback(colorScheme),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      email.isNotEmpty ? email : role,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: Colors.white.withValues(
                                              alpha: 0.88,
                                            ),
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Ketuk untuk buka profil',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: Colors.white.withValues(
                                              alpha: 0.8,
                                            ),
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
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
              child: CustomScrollView(
                physics: const ClampingScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.tune_rounded),
                              const SizedBox(width: 8),
                              Text(
                                'Filter & Tampilan Home',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Kategori Modul',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories.map((cat) {
                              return ChoiceChip(
                                label: Text(cat),
                                selected: _category == cat,
                                onSelected: (_) =>
                                    setState(() => _category = cat),
                              );
                            }).toList(),
                          ),
                          const Divider(height: 24),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.settings_outlined),
                            title: const Text('Pengaturan'),
                            subtitle: const Text(
                              'Tema, sinkronisasi & telemetri',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: _handleOpenSettings,
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Tampilkan Ringkasan Metrik'),
                            subtitle: const Text(
                              'User aktif, approval & crash-free',
                            ),
                            value: _showMetrics,
                            onChanged: (val) =>
                                setState(() => _showMetrics = val),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Builder(
              builder: (context) {
                final bottomPadding =
                    MediaQuery.viewPaddingOf(context).bottom + 16;
                return Container(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isLoggingOut
                                  ? null
                                  : () {
                                      setState(() {
                                        _category = 'Semua';
                                        _showMetrics = true;
                                      });
                                    },
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _isLoggingOut
                                  ? null
                                  : () {
                                      widget.onApplyFilter?.call(
                                        HomeEndFilterResult(
                                          category: _category,
                                          showMetricsSummary: _showMetrics,
                                        ),
                                      );
                                      Navigator.of(context).pop();
                                    },
                              child: const Text('Terapkan'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isLoggingOut ? null : _handleLogout,
                          icon: _isLoggingOut
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colorScheme.error,
                                  ),
                                )
                              : Icon(
                                  Icons.logout_rounded,
                                  color: colorScheme.error,
                                ),
                          label: Text(
                            _isLoggingOut ? 'Keluar...' : 'Logout',
                            style: TextStyle(
                              color: colorScheme.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: colorScheme.error.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarFallback(ColorScheme colorScheme) {
    return Icon(
      Icons.person_rounded,
      size: 28,
      color: colorScheme.onPrimaryContainer,
    );
  }
}
