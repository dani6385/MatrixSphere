// matrixsphere/lib/peresentation/screens/home/matrix_body.dart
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
  // 'all' = semua aplikasi, atau salah satu key: matrix_sphere, seller_sphere, dll.
  String _selectedAppKey = 'all';
  bool _showLogsOnly = false; // false = Crashes, true = Logs
  late Stream<List<TelemetryRecord>> _telemetryStream;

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

  void _updateStream() {
    final filter = _resolveFilter(_selectedAppKey);
    _telemetryStream = _showLogsOnly
        ? AppTelemetryService.instance.watchLogs(filterApp: filter, limit: 100)
        : AppTelemetryService.instance.watchCrashes(
            filterApp: filter,
            limit: 100,
          );
  }

  @override
  void initState() {
    super.initState();
    _updateStream();
  }

  void _onSelectFilter(String key) {
    if (_selectedAppKey == key) return;
    setState(() {
      _selectedAppKey = key;
      _updateStream();
    });
  }

  void _onToggleMode(bool showLogs) {
    if (_showLogsOnly == showLogs) return;
    setState(() {
      _showLogsOnly = showLogs;
      _updateStream();
    });
  }

  Future<void> _deleteSingleRecord(TelemetryRecord item) async {
    try {
      await AppTelemetryService.instance.deleteRecord(
        appKey: item.appKey,
        recordId: item.id,
        isLog: _showLogsOnly,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Error dihapus dari RTDB. Tutup issue di Firebase Console Crashlytics jika perlu.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus dari RTDB: $e')));
    }
  }

  Future<void> _confirmClearAll() async {
    final filter = _resolveFilter(_selectedAppKey);
    final targetLabel = filter?.label ?? 'Semua Aplikasi';
    final jenis = _showLogsOnly ? 'log' : 'crash';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus Semua $jenis?'),
        content: Text(
          'Seluruh data $jenis untuk "$targetLabel" akan dihapus permanen dari RTDB.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AppTelemetryService.instance.clearRecords(
        filterApp: filter,
        isLog: _showLogsOnly,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Semua $jenis ($targetLabel) berhasil dihapus dari RTDB.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal membersihkan RTDB: $e')));
    }
  }

  Map<String, dynamic> _extractDeviceMap(TelemetryRecord item) {
    final rawDevice = item.extra['device'];
    if (rawDevice is Map) {
      return rawDevice.map((k, v) => MapEntry(k.toString(), v));
    }
    return const <String, dynamic>{};
  }

  String _formatDeviceSummary(TelemetryRecord item) {
    final dev = _extractDeviceMap(item);
    if (dev.isEmpty) return 'Perangkat: -';

    final platform = (dev['platform'] ?? 'unknown').toString();
    final model = (dev['device_model'] ?? 'unknown').toString();
    final os = (dev['os_version'] ?? '').toString();

    return os.isNotEmpty ? '$platform • $model ($os)' : '$platform • $model';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Toggle mode Crashes vs Logs + Tombol Bersihkan
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.bug_report_outlined),
                      label: Text('Crashes'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.receipt_long_outlined),
                      label: Text('Logs'),
                    ),
                  ],
                  selected: {_showLogsOnly},
                  onSelectionChanged: (selection) =>
                      _onToggleMode(selection.first),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Hapus semua pada filter ini',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: _confirmClearAll,
              ),
            ],
          ),
        ),

        // Filter 5 Aplikasi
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
                  onSelected: (_) => _onSelectFilter(key),
                ),
              );
            }).toList(),
          ),
        ),

        // Daftar Real-Time dari RTDB
        Expanded(
          child: StreamBuilder<List<TelemetryRecord>>(
            stream: _telemetryStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Gagal memuat data: ${snapshot.error}'),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final records = snapshot.data ?? const <TelemetryRecord>[];
              if (records.isEmpty) {
                return Center(
                  child: Text(
                    _showLogsOnly
                        ? 'Belum ada log aktivitas'
                        : 'Belum ada laporan crash',
                  ),
                );
              }

              return ListView.separated(
                itemCount: records.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = records[index];
                  final timeText = DateTime.fromMillisecondsSinceEpoch(
                    item.timestamp,
                  ).toLocal().toString();

                  final isFatalOrError =
                      item.level == 'fatal' || item.level == 'error';
                  final deviceSummary = _formatDeviceSummary(item);
                  final deviceMap = _extractDeviceMap(item);
                  final deviceDetailsText = deviceMap.isEmpty
                      ? '-'
                      : deviceMap.entries
                            .map((e) => '  ${e.key}: ${e.value}')
                            .join('\n');

                  return ListTile(
                    leading: Icon(
                      _showLogsOnly ? Icons.info_outline : Icons.bug_report,
                      color: isFatalOrError ? Colors.red : Colors.blueGrey,
                    ),
                    title: Text(
                      item.message.isNotEmpty
                          ? item.message
                          : (item.error ?? 'Tanpa pesan'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${item.appLabel} • [${item.level.toUpperCase()}] • $deviceSummary\n$timeText',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Tandai diperbaiki & hapus',
                      icon: const Icon(
                        Icons.check_circle_outline,
                        color: Colors.green,
                      ),
                      onPressed: () => _deleteSingleRecord(item),
                    ),
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: Text('${item.appLabel} (${item.level})'),
                          content: SingleChildScrollView(
                            child: SelectableText(
                              'Message: ${item.message}\n'
                              'Error: ${item.error ?? "-"}\n'
                              'Route: ${item.route ?? "-"}\n'
                              'UID: ${item.uid ?? "-"}\n'
                              'Device:\n$deviceDetailsText\n\n'
                              'StackTrace:\n${item.stackTrace ?? "-"}',
                            ),
                          ),
                          actions: [
                            TextButton.icon(
                              onPressed: () async {
                                Navigator.of(dialogContext).pop();
                                await _deleteSingleRecord(item);
                              },
                              icon: const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              ),
                              label: const Text('Diperbaiki & Hapus'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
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
