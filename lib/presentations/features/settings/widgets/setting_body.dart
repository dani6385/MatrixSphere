import 'package:flutter/material.dart';
import 'setting_data.dart';

class SettingBody extends StatefulWidget {
  final SettingData data;
  final ValueChanged<SettingData> onChanged;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onClearCache;
  final VoidCallback? onLogout;

  const SettingBody({
    super.key,
    required this.data,
    required this.onChanged,
    this.onOpenProfile,
    this.onOpenCompanyProfile,
    this.onClearCache,
    this.onLogout,
  });

  @override
  State<SettingBody> createState() => _SettingBodyState();
}

class _SettingBodyState extends State<SettingBody> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(String title, String subtitle) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) || subtitle.toLowerCase().contains(q);
  }

  String _syncLabel(SyncIntervalOption option) {
    switch (option) {
      case SyncIntervalOption.realtime:
        return 'Realtime (Stream)';
      case SyncIntervalOption.seconds15:
        return 'Setiap 15 detik';
      case SyncIntervalOption.seconds30:
        return 'Setiap 30 detik';
      case SyncIntervalOption.minute1:
        return 'Setiap 1 menit';
      case SyncIntervalOption.minutes5:
        return 'Setiap 5 menit';
    }
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Ikuti sistem';
      case ThemeMode.light:
        return 'Terang';
      case ThemeMode.dark:
        return 'Gelap';
    }
  }

  Future<void> _pickThemeMode() async {
    final selected = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih Tema Aplikasi'),
        children: [
          for (final mode in ThemeMode.values)
            RadioListTile<ThemeMode>(
              value: mode,
              // ignore: deprecated_member_use
              groupValue: widget.data.themeMode,
              title: Text(_themeLabel(mode)),
              // ignore: deprecated_member_use
              onChanged: (v) => Navigator.pop(context, v),
            ),
        ],
      ),
    );
    if (selected != null) {
      widget.onChanged(widget.data.copyWith(themeMode: selected));
    }
  }

  Future<void> _pickSyncInterval() async {
    final selected = await showDialog<SyncIntervalOption>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Interval Sinkronisasi'),
        children: [
          for (final opt in SyncIntervalOption.values)
            RadioListTile<SyncIntervalOption>(
              value: opt,
              // ignore: deprecated_member_use
              groupValue: widget.data.syncInterval,
              title: Text(_syncLabel(opt)),
              // ignore: deprecated_member_use
              onChanged: (v) => Navigator.pop(context, v),
            ),
        ],
      ),
    );
    if (selected != null) {
      widget.onChanged(widget.data.copyWith(syncInterval: selected));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = widget.data;

    final showDisplay =
        _matches('Tema Aplikasi', _themeLabel(d.themeMode)) ||
        _matches('Material 3', 'Gunakan komponen UI terbaru');

    final showNotif =
        _matches('Notifikasi Push', 'Peringatan approval, chat, dan sistem') ||
        _matches('Hanya Alert Kritis', 'Saring peringatan level critical') ||
        _matches('Suara Notifikasi', 'Bunyi saat alert masuk');

    final showSync =
        _matches('Interval Sinkronisasi', _syncLabel(d.syncInterval)) ||
        _matches('Sinkronisasi Wi-Fi Saja', 'Hemat kuota seluler saat telemetri') ||
        _matches('Bersihkan Cache Lokal', 'Hapus data sementara & gambar');

    final showSecurity =
        _matches('Kunci Sesi Otomatis', 'Minta verifikasi saat kembali') ||
        _matches('Laporan Crash & Telemetry', 'Kirim log error ke crash_reports');

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari pengaturan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Akun & Organisasi
          if (widget.onOpenProfile != null || widget.onOpenCompanyProfile != null) ...[
            const _SectionTitle('Akun & Organisasi'),
            Card(
              child: Column(
                children: [
                  if (widget.onOpenProfile != null)
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: const Text('Profil Pengguna'),
                      subtitle: const Text('Identitas, kontak, dan status akun'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: widget.onOpenProfile,
                    ),
                  if (widget.onOpenProfile != null &&
                      widget.onOpenCompanyProfile != null)
                    const Divider(height: 1),
                  if (widget.onOpenCompanyProfile != null)
                    ListTile(
                      leading: const Icon(Icons.apartment_outlined),
                      title: const Text('Profil Perusahaan'),
                      subtitle: const Text('Data organisasi & verifikasi'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: widget.onOpenCompanyProfile,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Tampilan
          if (showDisplay) ...[
            const _SectionTitle('Tampilan'),
            Card(
              child: Column(
                children: [
                  if (_matches('Tema Aplikasi', _themeLabel(d.themeMode)))
                    ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: const Text('Tema Aplikasi'),
                      subtitle: Text(_themeLabel(d.themeMode)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _pickThemeMode,
                    ),
                  if (_matches('Material 3', 'Gunakan komponen UI terbaru')) ...[
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.auto_awesome_mosaic_outlined),
                      title: const Text('Material 3'),
                      subtitle: const Text('Gunakan komponen UI terbaru'),
                      value: d.useMaterial3,
                      onChanged: (v) =>
                          widget.onChanged(d.copyWith(useMaterial3: v)),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Notifikasi
          if (showNotif) ...[
            const _SectionTitle('Notifikasi & Alert'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Notifikasi Push'),
                    subtitle: const Text('Peringatan approval, chat, dan sistem'),
                    value: d.pushNotifications,
                    onChanged: (v) =>
                        widget.onChanged(d.copyWith(pushNotifications: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.warning_amber_rounded),
                    title: const Text('Hanya Alert Kritis'),
                    subtitle: const Text('Saring peringatan level critical'),
                    value: d.criticalAlertsOnly,
                    onChanged: d.pushNotifications
                        ? (v) => widget.onChanged(
                            d.copyWith(criticalAlertsOnly: v),
                          )
                        : null,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.volume_up_outlined),
                    title: const Text('Suara Notifikasi'),
                    subtitle: const Text('Bunyi saat alert masuk'),
                    value: d.soundEnabled,
                    onChanged: d.pushNotifications
                        ? (v) => widget.onChanged(d.copyWith(soundEnabled: v))
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Sinkronisasi & Penyimpanan
          if (showSync) ...[
            const _SectionTitle('Sinkronisasi & Penyimpanan'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.sync),
                    title: const Text('Interval Sinkronisasi'),
                    subtitle: Text(_syncLabel(d.syncInterval)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pickSyncInterval,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.wifi_outlined),
                    title: const Text('Sinkronisasi Wi-Fi Saja'),
                    subtitle: const Text('Hemat kuota seluler saat telemetri'),
                    value: d.wifiOnlySync,
                    onChanged: (v) =>
                        widget.onChanged(d.copyWith(wifiOnlySync: v)),
                  ),
                  if (widget.onClearCache != null) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.cleaning_services_outlined),
                      title: const Text('Bersihkan Cache Lokal'),
                      subtitle: const Text('Hapus data sementara & gambar'),
                      onTap: widget.onClearCache,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Keamanan & Diagnostik
          if (showSecurity) ...[
            const _SectionTitle('Keamanan & Diagnostik'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.lock_clock_outlined),
                    title: const Text('Kunci Sesi Otomatis'),
                    subtitle: const Text('Minta verifikasi saat kembali'),
                    value: d.sessionLockEnabled,
                    onChanged: (v) =>
                        widget.onChanged(d.copyWith(sessionLockEnabled: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.bug_report_outlined),
                    title: const Text('Laporan Crash & Telemetry'),
                    subtitle: const Text('Kirim log error ke crash_reports'),
                    value: d.crashReporting,
                    onChanged: (v) =>
                        widget.onChanged(d.copyWith(crashReporting: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Info Aplikasi
          const _SectionTitle('Tentang Aplikasi'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Versi'),
                  subtitle: Text(d.appVersion),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('Lingkungan'),
                  subtitle: Text(d.environmentLabel),
                ),
              ],
            ),
          ),

          if (widget.onLogout != null) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: widget.onLogout,
              icon: Icon(Icons.logout, color: scheme.error),
              label: Text(
                'Keluar dari Sesi',
                style: TextStyle(color: scheme.error),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
      ),
    );
  }
}
