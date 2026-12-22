import 'package:flutter/material.dart';
import 'simulation_data.dart';

class SimulationMainDrawer extends StatelessWidget {
  final SimulationCompanyDrawer company;
  final ValueChanged<CakeRecipePreset>? onSelectPreset;
  final VoidCallback? onNavigateHome;
  final VoidCallback? onNavigateFinancial;
  final VoidCallback? onNavigateTransaction;
  final VoidCallback? onNavigateManagement;
  final VoidCallback? onNavigateStreaming;
  final VoidCallback? onNavigateSettings;

  const SimulationMainDrawer({
    super.key,
    required this.company,
    this.onSelectPreset,
    this.onNavigateHome,
    this.onNavigateFinancial,
    this.onNavigateTransaction,
    this.onNavigateManagement,
    this.onNavigateStreaming,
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
                        Colors.black.withValues(alpha: 0.8),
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
                              Icons.cake_outlined,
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
                                company.subtitle,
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
                if (onSelectPreset != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Text(
                      'PRESET RESEP KUE',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.cookie_outlined),
                    title: const Text('Kue Kering Mentega'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectPreset!(CakeRecipePreset.butterCookies);
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.grid_view_outlined),
                    title: const Text('Brownies Potong'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectPreset!(CakeRecipePreset.browniesBox);
                    },
                  ),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.bakery_dining_outlined),
                    title: const Text('Bolu Gulung Pack'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectPreset!(CakeRecipePreset.spongeRoll);
                    },
                  ),
                  const Divider(height: 18),
                ],
                if (onNavigateHome != null)
                  ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: const Text('Beranda'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateHome!();
                    },
                  ),
                if (onNavigateFinancial != null)
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Keuangan & Grafik'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateFinancial!();
                    },
                  ),
                if (onNavigateTransaction != null)
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: const Text('Transaksi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTransaction!();
                    },
                  ),
                if (onNavigateManagement != null)
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Manajemen Pekerja'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateManagement!();
                    },
                  ),
                if (onNavigateStreaming != null)
                  ListTile(
                    leading: const Icon(Icons.videocam_outlined),
                    title: const Text('Live Streaming'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateStreaming!();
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
