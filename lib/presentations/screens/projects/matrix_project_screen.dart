// lib/presentations/screens/projects/matrix_project_screen.dart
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

class MatrixProjectScreen extends StatefulWidget {
  const MatrixProjectScreen({super.key});

  @override
  State<MatrixProjectScreen> createState() => _MatrixProjectScreenState();
}

class _MatrixProjectScreenState extends State<MatrixProjectScreen> {
  MonitoredApp? _selectedFilter;
  late final Stream<List<CrashReportRecord>> _reportsStream;

  @override
  void initState() {
    super.initState();
    crashlyticsService.setCustomKey('app_name', 'matrix_sphere');
    crashlyticsService.setCustomKey('screen', 'CrashProjectScreen');
    _reportsStream = crashReportRtdbService.watchReportsForApps(
      MonitoredApp.values.map((e) => e.keyName).toList(),
      limitPerApp: 30,
    );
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
                'Aplikasi Terpantau',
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