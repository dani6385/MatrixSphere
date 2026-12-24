import 'package:flutter/material.dart';

class SettingPreferencesData {
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final bool crashTelemetryEnabled;
  final bool autoSyncRtdb;
  final String companyPath;
  final String roleLabel;
  final String? userEmail;

  const SettingPreferencesData({
    this.themeMode = ThemeMode.system,
    this.notificationsEnabled = true,
    this.crashTelemetryEnabled = true,
    this.autoSyncRtdb = true,
    this.companyPath = 'company_profile',
    this.roleLabel = 'Matrix Staff',
    this.userEmail,
  });

  SettingPreferencesData copyWith({
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    bool? crashTelemetryEnabled,
    bool? autoSyncRtdb,
    String? companyPath,
    String? roleLabel,
    String? userEmail,
  }) {
    return SettingPreferencesData(
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      crashTelemetryEnabled:
          crashTelemetryEnabled ?? this.crashTelemetryEnabled,
      autoSyncRtdb: autoSyncRtdb ?? this.autoSyncRtdb,
      companyPath: companyPath ?? this.companyPath,
      roleLabel: roleLabel ?? this.roleLabel,
      userEmail: userEmail ?? this.userEmail,
    );
  }
}

class SettingBody extends StatelessWidget {
  final SettingPreferencesData preferences;
  final bool isLoading;
  final bool isBusy;
  final bool canManageUsers;
  final bool canEditCompany;
  final bool canAccessMonitor;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final ValueChanged<bool> onCrashTelemetryChanged;
  final ValueChanged<bool> onAutoSyncChanged;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onOpenManagement;
  final VoidCallback? onOpenMonitor;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;

  const SettingBody({
    super.key,
    required this.preferences,
    required this.isLoading,
    required this.isBusy,
    this.canManageUsers = false,
    this.canEditCompany = false,
    this.canAccessMonitor = false,
    this.errorMessage,
    required this.onRefresh,
    required this.onThemeModeChanged,
    required this.onNotificationsChanged,
    required this.onCrashTelemetryChanged,
    required this.onAutoSyncChanged,
    this.onOpenCompanyProfile,
    this.onOpenManagement,
    this.onOpenMonitor,
    this.onOpenHelpCenter,
    this.onLogout,
  });

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Terang';
      case ThemeMode.dark:
        return 'Gelap';
      case ThemeMode.system:
        return 'Ikuti Sistem';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        children: [
          // Kartu sesi & role
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                foregroundColor: colorScheme.onPrimaryContainer,
                child: const Icon(Icons.verified_user_outlined),
              ),
              title: Text(
                preferences.userEmail?.isNotEmpty == true
                    ? preferences.userEmail!
                    : 'Sesi MatrixSphere',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text('Role aktif: ${preferences.roleLabel}'),
            ),
          ),

          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                errorMessage!.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          _SectionTitle(title: 'Tampilan & Preferensi'),
          const SizedBox(height: 8),
          _GroupCard(
            children: [
              ListTile(
                leading: Icon(
                  Icons.brightness_6_outlined,
                  color: colorScheme.primary,
                ),
                title: const Text('Tema Aplikasi'),
                subtitle: Text(_themeLabel(preferences.themeMode)),
                trailing: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.settings_suggest_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined, size: 18),
                    ),
                  ],
                  selected: <ThemeMode>{preferences.themeMode},
                  onSelectionChanged: isBusy
                      ? null
                      : (selection) => onThemeModeChanged(selection.first),
                ),
              ),
              _divider(colorScheme),
              SwitchListTile(
                secondary: Icon(
                  Icons.notifications_outlined,
                  color: colorScheme.primary,
                ),
                title: const Text('Notifikasi Internal'),
                subtitle: const Text('Peringatan persetujuan & status sistem'),
                value: preferences.notificationsEnabled,
                onChanged: isBusy ? null : onNotificationsChanged,
              ),
            ],
          ),

          const SizedBox(height: 18),
          _SectionTitle(title: 'Telemetri & Sinkronisasi'),
          const SizedBox(height: 8),
          _GroupCard(
            children: [
              SwitchListTile(
                secondary: Icon(
                  Icons.cloud_sync_outlined,
                  color: colorScheme.primary,
                ),
                title: const Text('Sinkronisasi RTDB Otomatis'),
                subtitle: Text('Path aktif: ${preferences.companyPath}'),
                value: preferences.autoSyncRtdb,
                onChanged: isBusy ? null : onAutoSyncChanged,
              ),
              _divider(colorScheme),
              SwitchListTile(
                secondary: Icon(
                  Icons.bug_report_outlined,
                  color: colorScheme.primary,
                ),
                title: const Text('Telemetri & Crash Log'),
                subtitle: const Text('Kirim audit, log, dan crash ke UnifiedService'),
                value: preferences.crashTelemetryEnabled,
                onChanged: isBusy ? null : onCrashTelemetryChanged,
              ),
            ],
          ),

          const SizedBox(height: 18),
          _SectionTitle(title: 'Administrasi & Bantuan'),
          const SizedBox(height: 8),
          _GroupCard(
            children: [
              if (onOpenCompanyProfile != null) ...[
                ListTile(
                  leading: Icon(
                    Icons.apartment_rounded,
                    color: colorScheme.primary,
                  ),
                  title: const Text('Profil Perusahaan'),
                  subtitle: Text(
                    canEditCompany
                        ? 'Kelola logo, banner & identitas'
                        : 'Mode baca saja',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy ? null : onOpenCompanyProfile,
                ),
                _divider(colorScheme),
              ],
              if (canManageUsers && onOpenManagement != null) ...[
                ListTile(
                  leading: Icon(
                    Icons.manage_accounts_rounded,
                    color: colorScheme.primary,
                  ),
                  title: const Text('Approval & Akses UID'),
                  subtitle: const Text('Kelola role dan akses seller'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy ? null : onOpenManagement,
                ),
                _divider(colorScheme),
              ],
              if (canAccessMonitor && onOpenMonitor != null) ...[
                ListTile(
                  leading: Icon(
                    Icons.monitor_heart_outlined,
                    color: colorScheme.primary,
                  ),
                  title: const Text('Monitor & Troubleshoot'),
                  subtitle: const Text('Inspeksi log, crash, dan analitik'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isBusy ? null : onOpenMonitor,
                ),
                _divider(colorScheme),
              ],
              ListTile(
                leading: Icon(
                  Icons.help_outline_rounded,
                  color: colorScheme.primary,
                ),
                title: const Text('Pusat Bantuan'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: isBusy ? null : onOpenHelpCenter,
              ),
            ],
          ),

          if (onLogout != null) ...[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: isBusy ? null : onLogout,
              icon: Icon(Icons.logout_rounded, color: colorScheme.error),
              label: Text(
                'Keluar dari Sesi',
                style: TextStyle(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: BorderSide(
                  color: colorScheme.error.withValues(alpha: 0.5),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _divider(ColorScheme colorScheme) {
    return Divider(
      height: 1,
      indent: 56,
      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(children: children),
    );
  }
}
