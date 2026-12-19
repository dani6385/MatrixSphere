import 'package:flutter/material.dart';

class AccountEndDrawer extends StatelessWidget {
  final bool isNotificationsEnabled;
  final bool isBiometricEnabled;
  final ValueChanged<bool>? onNotificationsChanged;
  final ValueChanged<bool>? onBiometricChanged;
  final VoidCallback? onChangePassword;
  final VoidCallback? onClearCache;

  const AccountEndDrawer({
    super.key,
    this.isNotificationsEnabled = true,
    this.isBiometricEnabled = false,
    this.onNotificationsChanged,
    this.onBiometricChanged,
    this.onChangePassword,
    this.onClearCache,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Opsi & Keamanan',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'PREFERENSI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('Notifikasi Sistem'),
                    subtitle: const Text('Terima alert & laporan harian'),
                    value: isNotificationsEnabled,
                    onChanged: onNotificationsChanged,
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint),
                    title: const Text('Kunci Biometrik'),
                    subtitle: const Text('Gunakan sidik jari saat membuka app'),
                    value: isBiometricEnabled,
                    onChanged: onBiometricChanged,
                  ),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'KEAMANAN AKUN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_outlined),
                    title: const Text('Ubah Kata Sandi'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).pop();
                      if (onChangePassword != null) onChangePassword!();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.cleaning_services_outlined),
                    title: const Text('Bersihkan Cache Lokal'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).pop();
                      if (onClearCache != null) onClearCache!();
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_outlined, size: 18, color: Colors.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sesi Aktif • MatrixSessionAuth',
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
