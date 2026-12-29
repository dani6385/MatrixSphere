import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class AccountEndDrawer extends StatelessWidget {
  final String accountName;
  final String accountHandle;
  final String sessionStatus;
  final String? accountBannerUrl;
  final String? accountPhotoUrl;
  final VoidCallback? onOpenMikrotikConfig;
  final VoidCallback? onRotateApiKey;
  final VoidCallback? onLogout;

  const AccountEndDrawer({
    super.key,
    this.accountName = 'admin_mikrotik',
    this.accountHandle = 'Dani Nurjaman • MatrixSessionAuth',
    this.sessionStatus = 'Authenticated',
    this.accountBannerUrl,
    this.accountPhotoUrl,
    this.onOpenMikrotikConfig,
    this.onRotateApiKey,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner Account + Foto Account
          SizedBox(
            height: 205,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                accountBannerUrl != null && accountBannerUrl!.isNotEmpty
                    ? Image.network(
                        accountBannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _fallbackAccountBanner(colorScheme),
                      )
                    : _fallbackAccountBanner(colorScheme),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.84),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                color: colorScheme.surfaceContainerHighest,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child:
                                  accountPhotoUrl != null &&
                                      accountPhotoUrl!.isNotEmpty
                                  ? Image.network(
                                      accountPhotoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.admin_panel_settings,
                                        size: 30,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.admin_panel_settings,
                                      size: 30,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    accountName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    accountHandle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.teal.withValues(
                                        alpha: 0.35,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.tealAccent,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      sessionStatus,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                      ),
                                    ),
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
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                const ListTile(
                  leading: Icon(Icons.security),
                  title: Text('Token & Sesi'),
                  subtitle: Text('Firebase RTDB + Crashlytics linked'),
                ),
                ListTile(
                  leading: const Icon(Icons.router_outlined),
                  title: const Text('MikroTik Config'),
                  subtitle: const Text(
                    'IP, port API, hotspot & kredensial router',
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    onOpenMikrotikConfig?.call();
                    AppNavigation.pushToMikrotikConfig(context);
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.sync_lock),
                  title: const Text('Rotate Router API Key'),
                  subtitle: const Text('Perbarui akses RouterOS 8728/443'),
                  onTap: onRotateApiKey,
                ),
                const Divider(),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Zona Waktu'),
                  subtitle: Text('Asia/Jakarta (GMT+7)'),
                ),
              ],
            ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout Account'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackAccountBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.secondary, scheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
