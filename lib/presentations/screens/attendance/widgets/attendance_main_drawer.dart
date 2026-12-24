import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/attendance/data/attendance_data.dart';

class AttendanceDrawerUser {
  final String name;
  final String? roleOrEmail;
  final String? avatarUrl;
  final String? avatarAssetPath;

  const AttendanceDrawerUser({
    required this.name,
    this.roleOrEmail,
    this.avatarUrl,
    this.avatarAssetPath,
  });
}

class AttendanceDrawerCompany {
  final String name;
  final String? taglineOrAddress;
  final String? bannerUrl;
  final String? bannerAssetPath;
  final String? logoUrl;
  final String? logoAssetPath;

  const AttendanceDrawerCompany({
    required this.name,
    this.taglineOrAddress,
    this.bannerUrl,
    this.bannerAssetPath,
    this.logoUrl,
    this.logoAssetPath,
  });
}

enum AttendanceDrawerRoute {
  attendanceHome,
  attendanceHistory,
  leaveRequest,
  companyProfile,
  settings,
}

class AttendanceMainDrawer extends StatelessWidget {
  final AttendanceDrawerUser user;
  final AttendanceDrawerCompany company;
  final AttendanceDrawerRoute? activeRoute;
  final ValueChanged<AttendanceDrawerRoute>? onSelectRoute;
  final VoidCallback? onLogout;
  final String? appVersion;

  const AttendanceMainDrawer({
  super.key,
  this.user = AttendanceHardcodeData.defaultUser,
  this.company = AttendanceHardcodeData.defaultCompany,
  this.activeRoute = AttendanceDrawerRoute.attendanceHome,
  this.onSelectRoute,
  this.onLogout,
  this.appVersion = AttendanceHardcodeData.appVersion,
});


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Drawer(
      child: Column(
        children: [
          _DrawerCompanyBannerHeader(user: user, company: company),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerNavTile(
                  icon: Icons.fingerprint_rounded,
                  label: 'Absensi Hari Ini',
                  selected: activeRoute == AttendanceDrawerRoute.attendanceHome,
                  onTap: () => _handleRouteTap(
                    context,
                    AttendanceDrawerRoute.attendanceHome,
                  ),
                ),
                _DrawerNavTile(
                  icon: Icons.history_rounded,
                  label: 'Riwayat Absensi',
                  selected:
                      activeRoute == AttendanceDrawerRoute.attendanceHistory,
                  onTap: () => _handleRouteTap(
                    context,
                    AttendanceDrawerRoute.attendanceHistory,
                  ),
                ),
                _DrawerNavTile(
                  icon: Icons.event_note_rounded,
                  label: 'Pengajuan Izin / Cuti',
                  selected: activeRoute == AttendanceDrawerRoute.leaveRequest,
                  onTap: () => _handleRouteTap(
                    context,
                    AttendanceDrawerRoute.leaveRequest,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Divider(),
                ),
                _DrawerNavTile(
                  icon: Icons.business_rounded,
                  label: 'Profil Perusahaan',
                  selected: activeRoute == AttendanceDrawerRoute.companyProfile,
                  onTap: () => _handleRouteTap(
                    context,
                    AttendanceDrawerRoute.companyProfile,
                  ),
                ),
                _DrawerNavTile(
                  icon: Icons.settings_outlined,
                  label: 'Pengaturan',
                  selected: activeRoute == AttendanceDrawerRoute.settings,
                  onTap: () =>
                      _handleRouteTap(context, AttendanceDrawerRoute.settings),
                ),
              ],
            ),
          ),
          if (onLogout != null) ...[
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        Icons.logout_rounded,
                        color: colorScheme.error,
                      ),
                      title: Text(
                        'Keluar',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onLogout!();
                      },
                    ),
                    if (appVersion != null && appVersion!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Versi $appVersion',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ] else if (appVersion != null && appVersion!.isNotEmpty) ...[
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Versi $appVersion',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _handleRouteTap(BuildContext context, AttendanceDrawerRoute route) {
    Navigator.of(context).pop();
    onSelectRoute?.call(route);
  }
}

class _DrawerCompanyBannerHeader extends StatelessWidget {
  final AttendanceDrawerUser user;
  final AttendanceDrawerCompany company;

  const _DrawerCompanyBannerHeader({required this.user, required this.company});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(child: _buildBannerBackground(colorScheme)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _CompanyBadge(company: company),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              company.name,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (company.taglineOrAddress != null &&
                                company.taglineOrAddress!.isNotEmpty)
                              Text(
                                company.taglineOrAddress!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _UserAvatar(user: user),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (user.roleOrEmail != null &&
                                user.roleOrEmail!.isNotEmpty)
                              Text(
                                user.roleOrEmail!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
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

  Widget _buildBannerBackground(ColorScheme colorScheme) {
    if (company.bannerAssetPath != null &&
        company.bannerAssetPath!.isNotEmpty) {
      return Image.asset(
        company.bannerAssetPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
      );
    }
    if (company.bannerUrl != null && company.bannerUrl!.isNotEmpty) {
      return Image.network(
        company.bannerUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
      );
    }
    return _fallbackBanner(colorScheme);
  }

  Widget _fallbackBanner(ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.primary, colorScheme.primaryContainer],
        ),
      ),
    );
  }
}

class _CompanyBadge extends StatelessWidget {
  final AttendanceDrawerCompany company;

  const _CompanyBadge({required this.company});

  @override
  Widget build(BuildContext context) {
    Widget? logoChild;
    if (company.logoAssetPath != null && company.logoAssetPath!.isNotEmpty) {
      logoChild = Image.asset(
        company.logoAssetPath!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.apartment_rounded, size: 16, color: Colors.white),
      );
    } else if (company.logoUrl != null && company.logoUrl!.isNotEmpty) {
      logoChild = Image.network(
        company.logoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.apartment_rounded, size: 16, color: Colors.white),
      );
    }

    return Container(
      width: 28,
      height: 28,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child:
          logoChild ??
          const Icon(Icons.apartment_rounded, size: 16, color: Colors.white),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final AttendanceDrawerUser user;

  const _UserAvatar({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = _buildInitials(user.name);

    Widget fallback = CircleAvatar(
      radius: 26,
      backgroundColor: theme.colorScheme.secondaryContainer,
      child: Text(
        initials,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    if (user.avatarAssetPath != null && user.avatarAssetPath!.isNotEmpty) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: CircleAvatar(
          radius: 26,
          backgroundColor: theme.colorScheme.secondaryContainer,
          backgroundImage: AssetImage(user.avatarAssetPath!),
          onBackgroundImageError: (_, _) {},
          child: null,
        ),
      );
    }

    if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: CircleAvatar(
          radius: 26,
          backgroundColor: theme.colorScheme.secondaryContainer,
          backgroundImage: NetworkImage(user.avatarUrl!),
          onBackgroundImageError: (_, _) {},
          child: Text(
            initials,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: fallback,
    );
  }

  String _buildInitials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

class _DrawerNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: ListTile(
        selected: selected,
        selectedTileColor: colorScheme.primaryContainer.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(
          icon,
          color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
        ),
        title: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : colorScheme.onSurface,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
