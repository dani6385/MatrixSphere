import 'package:flutter/material.dart';

class MikrotikMetrics {
  final String cpuLoad;
  final String memoryUsage;
  final String uptime;
  final int activePppoe;
  final int activeHotspot;
  final String rxRate;
  final String txRate;

  const MikrotikMetrics({
    required this.cpuLoad,
    required this.memoryUsage,
    required this.uptime,
    required this.activePppoe,
    required this.activeHotspot,
    required this.rxRate,
    required this.txRate,
  });
}

class HomeBody extends StatelessWidget {
  final MikrotikMetrics metrics;
  final Future<void> Function()? onPullRefresh;
  final VoidCallback? onQuickReboot;
  final VoidCallback? onOpenLogs;

  const HomeBody({
    super.key,
    required this.metrics,
    this.onPullRefresh,
    this.onQuickReboot,
    this.onOpenLogs,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      _MetricItem('CPU Load', metrics.cpuLoad, Icons.memory),
      _MetricItem('Memory', metrics.memoryUsage, Icons.storage),
      _MetricItem('Uptime', metrics.uptime, Icons.schedule),
      _MetricItem('PPPoE Active', '${metrics.activePppoe}', Icons.cable),
      _MetricItem('Hotspot Active', '${metrics.activeHotspot}', Icons.wifi),
      _MetricItem('RX / TX', '${metrics.rxRate} / ${metrics.txRate}', Icons.swap_vert),
    ];

    return RefreshIndicator(
      onRefresh: onPullRefresh ?? () async {},
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const Text(
            'Status Resource & Trafik',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cards.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.45,
            ),
            itemBuilder: (_, i) {
              final item = cards[i];
              return Card(
                elevation: 0.5,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(item.icon, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text(
            'Aksi Cepat',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: onOpenLogs,
                icon: const Icon(Icons.article_outlined),
                label: const Text('Router Log'),
              ),
              OutlinedButton.icon(
                onPressed: onQuickReboot,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reboot Router'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricItem {
  final String label;
  final String value;
  final IconData icon;
  const _MetricItem(this.label, this.value, this.icon);
}
