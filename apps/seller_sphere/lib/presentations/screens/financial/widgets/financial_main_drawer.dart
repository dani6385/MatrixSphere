import 'package:flutter/material.dart';
import 'financial_data.dart';

class FinancialMainDrawer extends StatelessWidget {
  final FinancialCompanyDrawer company;
  final FinancialGranularity granularity;
  final ValueChanged<FinancialGranularity>? onSelectGranularity;
  final VoidCallback? onNavigateHome;
  final VoidCallback? onNavigateManagement;
  final VoidCallback? onNavigateAttendanceHistory;
  final VoidCallback? onNavigateStreaming;
  final VoidCallback? onNavigateNotifications;
  final VoidCallback? onNavigateSettings;

  const FinancialMainDrawer({
    super.key,
    required this.company,
    this.granularity = FinancialGranularity.monthly,
    this.onSelectGranularity,
    this.onNavigateHome,
    this.onNavigateManagement,
    this.onNavigateAttendanceHistory,
    this.onNavigateStreaming,
    this.onNavigateNotifications,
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
                              Icons.account_balance,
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
                if (onSelectGranularity != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Text(
                      'PERIODE LAPORAN',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    selected: granularity == FinancialGranularity.monthly,
                    leading: const Icon(Icons.calendar_view_month),
                    title: const Text('Grafik Bulanan'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectGranularity!(FinancialGranularity.monthly);
                    },
                  ),
                  ListTile(
                    dense: true,
                    selected: granularity == FinancialGranularity.yearly,
                    leading: const Icon(Icons.insights),
                    title: const Text('Grafik Tahunan'),
                    onTap: () {
                      Navigator.pop(context);
                      onSelectGranularity!(FinancialGranularity.yearly);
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
                if (onNavigateManagement != null)
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Manajemen Pekerja'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateManagement!();
                    },
                  ),
                if (onNavigateAttendanceHistory != null)
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Riwayat Absensi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateAttendanceHistory!();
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
                if (onNavigateNotifications != null)
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Notifikasi'),
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateNotifications!();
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
