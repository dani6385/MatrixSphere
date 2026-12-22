import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class VoucherMainDrawer extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? bannerUrl;
  final String? photoUrl;
  final String currentRoute;

  const VoucherMainDrawer({
    super.key,
    this.title = 'Mikrotik Voucher Hub',
    this.subtitle = 'Rumahonline • MatrixSphere',
    this.bannerUrl,
    this.photoUrl,
    this.currentRoute = '/admin-mikrotik/voucher',
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner + Foto
          SizedBox(
            height: 200,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                bannerUrl != null && bannerUrl!.isNotEmpty
                    ? Image.network(
                        bannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
                      )
                    : _fallbackBanner(colorScheme),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.20),
                        Colors.black.withValues(alpha: 0.82),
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
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white, width: 2),
                                color: colorScheme.surfaceContainerHighest,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: photoUrl != null && photoUrl!.isNotEmpty
                                  ? Image.network(
                                      photoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.confirmation_number,
                                        size: 30,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.confirmation_number,
                                      size: 30,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.88),
                                      fontSize: 12,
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
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: const Text('Home Router'),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/admin-mikrotik');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.confirmation_number_outlined),
                  title: const Text('Daftar Voucher'),
                  selected: currentRoute == '/admin-mikrotik/voucher',
                  onTap: () => Navigator.pop(context),
                ),
                ListTile(
                  leading: const Icon(Icons.people_alt_outlined),
                  title: const Text('Member Mikrotik'),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/admin-mikrotik/member');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.gamepad_outlined),
                  title: const Text('Controller Panel'),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/admin-mikrotik/controller');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.manage_accounts_outlined),
                  title: const Text('Account Mikrotik'),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/admin-mikrotik/account');
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: const Text('Matrix Home'),
                  onTap: () {
                    Navigator.pop(context);
                    context.go('/matrix-home');
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Voucher Drawer • MatrixSphere',
              style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
