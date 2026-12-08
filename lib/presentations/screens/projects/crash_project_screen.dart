import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

enum MonitoredApp {
  sellerSphere('seller_sphere', 'Seller Sphere', 'com.seller.sphere'),
  shopSphere('shop_sphere', 'Shop Sphere', 'com.Shop.sphere'),
  adminMikrotik('admin_mikrotik', 'Admin Mikrotik', 'com.admin.mikrotik'),
  clientConnect('client_connect', 'Client Connect', 'com.client.connectivity');

  final String keyName;
  final String title;
  final String packageName;

  const MonitoredApp(this.keyName, this.title, this.packageName);
}

class CrashProjectScreen extends StatefulWidget {
  const CrashProjectScreen({super.key});

  @override
  State<CrashProjectScreen> createState() => _CrashProjectScreenState();
}

class _CrashProjectScreenState extends State<CrashProjectScreen> {
  MonitoredApp? _selectedFilter;
  MonitoredApp _targetApp = MonitoredApp.sellerSphere;
  final TextEditingController _reasonController =
      TextEditingController(text: 'rtdb_permission_denied');
  final TextEditingController _messageController = TextEditingController(
    text: 'Uji laporan error tersimpan ke RTDB dari matrix_sphere',
  );
  bool _isFatal = false;
  bool _isSending = false;

  late final Stream<List<CrashReportRecord>> _reportsStream;

  @override
  void initState() {
    super.initState();
    crashlyticsService.setCustomKey('screen', 'CrashProjectScreen');
    _reportsStream = crashReportRtdbService.watchReportsForApps(
      MonitoredApp.values.map((e) => e.keyName).toList(),
      limitPerApp: 30,
    );
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _saveAndRecordReport() async {
    final reason = _reasonController.text.trim().isEmpty
        ? 'manual_project_error'
        : _reasonController.text.trim();
    final message = _messageController.text.trim().isEmpty
        ? 'Error tidak disebutkan'
        : _messageController.text.trim();

    setState(() => _isSending = true);
    try {
      final stack = StackTrace.current;

      // 1. Kirim ke Firebase Crashlytics
      await crashlyticsService.setCustomKey('monitored_app', _targetApp.keyName);
      await crashlyticsService.setCustomKey(
        'monitored_package',
        _targetApp.packageName,
      );
      await crashlyticsService.log('[${_targetApp.keyName}] $reason: $message');
      await crashlyticsService.recordError(
        Exception(message),
        stack,
        reason: '${_targetApp.keyName}_$reason',
        fatal: _isFatal,
        information: [
          'app_name: ${_targetApp.keyName}',
          'package: ${_targetApp.packageName}',
          'source: CrashProjectScreen',
        ],
      );

      // 2. Simpan ke Realtime Database agar tampil lintas sesi/perangkat
      await crashReportRtdbService.saveReport(
        appKey: _targetApp.keyName,
        appTitle: _targetApp.title,
        packageName: _targetApp.packageName,
        reason: reason,
        message: message,
        stackTrace: stack,
        fatal: _isFatal,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Laporan ${_targetApp.title} tersimpan ke RTDB & Crashlytics.',
            ),
          ),
        );
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'rtdb_save_crash_report_failed',
        information: ['targetApp: ${_targetApp.keyName}'],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal menyimpan laporan ke RTDB: $e')),
        );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crashlytics Project • Matrix Sphere'),
      ),
      body: StreamBuilder<List<CrashReportRecord>>(
        stream: _reportsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Gagal membaca laporan RTDB: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final allRecords = snapshot.data ?? const <CrashReportRecord>[];
          final filteredRecords = _selectedFilter == null
              ? allRecords
              : allRecords
                  .where((r) => r.appKey == _selectedFilter!.keyName)
                  .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Aplikasi Terpantau (RTDB)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.55,
                children: MonitoredApp.values.map((app) {
                  final count =
                      allRecords.where((r) => r.appKey == app.keyName).length;
                  final selected = _selectedFilter == app;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        _selectedFilter = selected ? null : app;
                      });
                    },
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              app.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              app.packageName,
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Laporan RTDB: $count',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Catat Laporan Error ke RTDB & Crashlytics',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<MonitoredApp>(
                        initialValue: _targetApp,
                        decoration: const InputDecoration(
                          labelText: 'Aplikasi Sumber',
                          border: OutlineInputBorder(),
                        ),
                        items: MonitoredApp.values
                            .map(
                              (app) => DropdownMenuItem(
                                value: app,
                                child: Text('${app.title} (${app.keyName})'),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _targetApp = val);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _reasonController,
                        decoration: const InputDecoration(
                          labelText: 'Reason / Kode Error',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          labelText: 'Detail Pesan Error',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tandai sebagai Fatal'),
                        value: _isFatal,
                        onChanged: (val) => setState(() => _isFatal = val),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _isSending ? null : _saveAndRecordReport,
                          icon: const Icon(Icons.cloud_upload),
                          label: Text(
                            _isSending
                                ? 'Menyimpan...'
                                : 'Simpan ke RTDB & Crashlytics',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedFilter == null
                        ? 'Daftar Laporan RTDB (${filteredRecords.length})'
                        : 'Laporan ${_selectedFilter!.title} (${filteredRecords.length})',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_selectedFilter != null)
                    TextButton(
                      onPressed: () => setState(() => _selectedFilter = null),
                      child: const Text('Tampilkan Semua'),
                    ),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.waiting &&
                  allRecords.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filteredRecords.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('Belum ada laporan error di RTDB.'),
                  ),
                )
              else
                ...filteredRecords.map((record) {
                  final dt = record.timestamp;
                  final timeStr =
                      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        record.fatal
                            ? Icons.error_outline
                            : Icons.warning_amber_rounded,
                      ),
                      title: Text(
                        '${record.appTitle.isNotEmpty ? record.appTitle : record.appKey} • ${record.reason}',
                      ),
                      subtitle: Text(
                        '${record.message}${record.uid != null && record.uid!.isNotEmpty ? '\nUID: ${record.uid}' : ''}',
                      ),
                      isThreeLine:
                          record.uid != null && record.uid!.isNotEmpty,
                      trailing: Text(timeStr),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}