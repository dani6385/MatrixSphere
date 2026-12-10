// matrixsphere/lib/peresentation/screens/home/shop_body.dart
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
// Sesuaikan import relatif dengan lokasi AppTelemetryService di project kamu:
// import 'package:.../app_telemetry_service.dart';

class MatrixMonitorBody extends StatefulWidget {
  const MatrixMonitorBody({super.key});

  @override
  State<MatrixMonitorBody> createState() => _MatrixMonitorBodyState();
}

class _MatrixMonitorBodyState extends State<MatrixMonitorBody> {
  // 'all' = semua aplikasi, atau salah satu key: shop_sphere, seller_sphere, dll.
  String _selectedAppKey = 'all';

  static const List<Map<String, String>> _appFilters = [
    {'key': 'all', 'label': 'Semua'},
    {'key': 'shop_sphere', 'label': 'Shop Sphere'},
    {'key': 'seller_sphere', 'label': 'Seller Sphere'},
    {'key': 'admin_mikrotik', 'label': 'Admin Mikrotik'},
    {'key': 'client_connect', 'label': 'Client Connect'},
    {'key': 'matrix_sphere', 'label': 'Matrix Sphere'},
  ];

  MatrixAppSource? _resolveFilter(String key) {
    if (key == 'all') return null;
    for (final app in MatrixAppSource.values) {
      if (app.key == key) return app;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final activeFilter = _resolveFilter(_selectedAppKey);

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: _appFilters.map((item) {
              final key = item['key']!;
              final label = item['label']!;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _selectedAppKey == key,
                  onSelected: (_) => setState(() => _selectedAppKey = key),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<TelemetryRecord>>(
            stream: AppTelemetryService.instance.watchCrashes(
              filterApp: activeFilter,
              limit: 100,
            ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Gagal memuat crash: ${snapshot.error}'),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final records = snapshot.data ?? const <TelemetryRecord>[];
              if (records.isEmpty) {
                return const Center(child: Text('Belum ada laporan crash'));
              }

              return ListView.separated(
                itemCount: records.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = records[index];
                  final timeText = DateTime.fromMillisecondsSinceEpoch(
                    item.timestamp,
                  ).toLocal().toString();

                  return ListTile(
                    leading: const Icon(Icons.bug_report, color: Colors.red),
                    title: Text(
                      item.message.isNotEmpty
                          ? item.message
                          : (item.error ?? 'Crash tanpa pesan'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('${item.appLabel} • $timeText'),
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text('${item.appLabel} (${item.level})'),
                          content: SingleChildScrollView(
                            child: SelectableText(
                              'Error: ${item.error ?? "-"}\n'
                              'Route: ${item.route ?? "-"}\n'
                              'UID: ${item.uid ?? "-"}\n\n'
                              'StackTrace:\n${item.stackTrace ?? "-"}',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Tutup'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
