import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/screens/monitors/data/monitor_data.dart';

class MonitorMainDrawer extends StatelessWidget {
  final MonitorCompanyDrawerData company;
  final String selectedAppKey;
  final ValueChanged<String>? onSelectAppKey;
  final VoidCallback? onNavigateHome;
  final VoidCallback? onNavigateStreaming;
  final VoidCallback? onNavigateFinancial;
  final VoidCallback? onNavigateTransaction;
  final VoidCallback? onNavigateSimulation;
  final VoidCallback? onNavigateSettings;

  const MonitorMainDrawer({
    super.key,
    required this.company,
    this.selectedAppKey = 'all',
    this.onSelectAppKey,
    this.onNavigateHome,
    this.onNavigateStreaming,
    this.onNavigateFinancial,
    this.onNavigateTransaction,
    this.onNavigateSimulation,
    this.onNavigateSettings,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Banner + Foto/Logo Perusahaan
          SizedBox(
            height: 196,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  company.bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.primary, scheme.primaryContainer],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.88),
                              width: 2,
                            ),
                            color: scheme.surface,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.network(
                            company.photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.monitor_heart_outlined,
                              color: scheme.primary,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                company.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                company.tagline,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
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
                if (onSelectAppKey != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Text(
                      'APLIKASI DIPANTAU',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                    ),
                  ),
                  for (final app in MonitorSeed.appFilters)
                    ListTile(
                      dense: true,
                      selected: selectedAppKey == app.key,
                      leading: const Icon(Icons.apps_outlined),
                      title: Text(app.label),
                      onTap: () {
                        Navigator.pop(context);
                        onSelectAppKey!(app.key);
                      },
                    ),
                  const Divider(height: 18),
                ],
                if (onNavigateHome != null)
                  ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: const Text('Home'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateHome!();
                    },
                  ),
                if (onNavigateStreaming != null)
                  ListTile(
                    leading: const Icon(Icons.videocam_outlined),
                    title: const Text('Streaming'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateStreaming!();
                    },
                  ),
                if (onNavigateFinancial != null)
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Financial'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateFinancial!();
                    },
                  ),
                if (onNavigateTransaction != null)
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: const Text('Transaction'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTransaction!();
                    },
                  ),
                if (onNavigateSimulation != null)
                  ListTile(
                    leading: const Icon(Icons.calculate_outlined),
                    title: const Text('Simulation'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateSimulation!();
                    },
                  ),
              ],
            ),
          ),

          if (onNavigateSettings != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Pengaturan'),
              onTap: () {
                Navigator.pop(context);
                onNavigateSettings!();
              },
            ),
          ],
        ],
      ),
    );
  }
}
