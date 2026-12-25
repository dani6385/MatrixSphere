// matrixsphere/lib/presentations/screens/monitors/widgets/matrix_monitor_body.dart
import 'dart:async';
import 'dart:core';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_services/shared_services.dart';

enum _MonitorMode { crashes, logs, analytics }

class MatrixMonitorBody extends StatefulWidget {
  const MatrixMonitorBody({super.key});

  @override
  State<MatrixMonitorBody> createState() => _MatrixMonitorBodyState();
}

class _MatrixMonitorBodyState extends State<MatrixMonitorBody> {
  final MatrixRoleGuard _roleGuard = MatrixRoleGuard();
  //final DivisionAccessService _divisionAccessService = DivisionAccessService();
  final UnifiedService _unifiedService = UnifiedService.instance;

  _MonitorMode _mode = _MonitorMode.crashes;
  late Stream<List<TelemetryRecord>> _telemetryStream;
  late Stream<List<AnalyticsEventRecord>> _analyticsStream;
  String _selectedDeviceModel = 'all';
  String _selectedPlatform = 'all';
  String _selectedAppKey = 'all';
  bool _showFilterChips = false;
  bool _isCheckingAccess = true;
  bool _hasMonitorAccess = false;
  bool _canDeleteTelemetry = false;
  String? _accessDeniedMessage;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute('/monitors');
    unawaited(
      _unifiedService.logScreenView(
        appKey: MatrixAppSource.matrixSphere.key,
        appLabel: MatrixAppSource.matrixSphere.label,
        screenName: 'matrix_monitor_body',
        screenClass: 'MatrixMonitorBody',
      ),
    );
    unawaited(_verifyMonitorAccess());
  }

  Future<void> _verifyMonitorAccess() async {
    final result = await _roleGuard.evaluateMatrixAccess(
      signOutOnReject: false,
    );

    final canView =
        result.isAllowed && await hasDivisionAccess(DivisionAccess.monitorView);
    final canDelete =
        result.isAllowed &&
        await hasDivisionAccess(DivisionAccess.itTelemetryDelete);

    if (!mounted) return;
    setState(() {
      _isCheckingAccess = false;
      _hasMonitorAccess = canView;
      _canDeleteTelemetry = canDelete;
      _accessDeniedMessage = result.isAllowed
          ? (canView
                ? null
                : 'Akses ditolak: akun Anda belum memiliki Divisi 5 (Perbaikan).')
          : result.rejectMessage;
      if (canView) {
        _updateStream();
      }
    });
  }

  static const List<Map<String, String>> _appFilters = [
    {'key': 'all', 'label': 'Semua'},
    {'key': 'shop_sphere', 'label': 'Shop Sphere'},
    {'key': 'seller_sphere', 'label': 'Seller Sphere'},
    {'key': 'admin_mikrotik', 'label': 'Admin Mikrotik'},
    {'key': 'client_connect', 'label': 'Client Connect'},
    {'key': 'matrix_sphere', 'label': 'Matrix Sphere'},
  ];

  static const List<Map<String, String>> _platformFilters = [
    {'key': 'all', 'label': 'Semua Platform'},
    {'key': 'android', 'label': 'Android'},
    {'key': 'ios', 'label': 'iOS'},
    {'key': 'web', 'label': 'Web'},
  ];

  MatrixAppSource? _resolveFilter(String key) {
    if (key == 'all') return null;
    for (final app in MatrixAppSource.values) {
      if (app.key == key) return app;
    }
    return null;
  }

  Stream<List<AnalyticsEventRecord>> _buildAnalyticsStream() {
    if (_selectedAppKey != 'all') {
      return _unifiedService.watchAnalyticsEventsByApp(
        _selectedAppKey,
        limit: 100,
      );
    }

    final appKeys = _appFilters
        .map((item) => item['key']!)
        .where((key) => key != 'all')
        .toList();

    return Stream<List<AnalyticsEventRecord>>.multi((controller) {
      final latestByApp = <String, List<AnalyticsEventRecord>>{
        for (final key in appKeys) key: <AnalyticsEventRecord>[],
      };
      final subs = appKeys.map((key) {
        return _unifiedService
            .watchAnalyticsEventsByApp(key, limit: 100)
            .listen((items) {
              latestByApp[key] = items;
              final merged = <AnalyticsEventRecord>[
                for (final list in latestByApp.values) ...list,
              ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
              if (!controller.isClosed) {
                controller.add(merged.take(100).toList());
              }
            }, onError: controller.addError);
      }).toList();

      controller.onCancel = () async {
        for (final sub in subs) {
          await sub.cancel();
        }
      };
    });
  }

  void _updateStream() {
    final filter = _resolveFilter(_selectedAppKey);
    _telemetryStream = _mode == _MonitorMode.logs
        ? _unifiedService.watchLogs(filterApp: filter, limit: 100)
        : _unifiedService.watchCrashes(filterApp: filter, limit: 100);
    _analyticsStream = _buildAnalyticsStream();
  }

  void _onSelectFilter(String key) {
    if (_selectedAppKey == key) return;
    setState(() {
      _selectedAppKey = key;
      _selectedDeviceModel = 'all';
      _updateStream();
    });
  }

  void _onModeChanged(_MonitorMode newMode) {
    if (_mode == newMode) return;
    setState(() {
      _mode = newMode;
      _selectedDeviceModel = 'all';
      _updateStream();
    });
  }

  Future<void> _deleteSingleRecord(TelemetryRecord item) async {
    if (!_canDeleteTelemetry) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akses ditolak: hanya divisi 5 (IT / izin hapus) telemetri yang dapat menghapus data.',
          ),
        ),
      );
      return;
    }
    final isLog = _mode == _MonitorMode.logs;
    try {
      await _unifiedService.deleteRecord(
        appKey: item.appKey,
        recordId: item.id,
        isLog: isLog,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isLog
                ? 'Log dihapus dari RTDB.'
                : 'Error dihapus dari RTDB. Tutup issue di Firebase Console Crashlytics jika perlu.',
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
    if (!_canDeleteTelemetry) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Akses ditolak: hanya divisi IT / izin hapus telemetri yang dapat menghapus semua data.',
          ),
        ),
      );
      return;
    }
    if (_mode == _MonitorMode.analytics) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pembersihan massal hanya tersedia untuk Crashes dan Logs.',
          ),
        ),
      );
      return;
    }

    final filter = _resolveFilter(_selectedAppKey);
    final targetLabel = filter?.label ?? 'Semua Aplikasi';
    final isLog = _mode == _MonitorMode.logs;
    final jenis = isLog ? 'log' : 'crash';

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
      await _unifiedService.clearRecords(filterApp: filter, isLog: isLog);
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

  String _telemetryPlatform(TelemetryRecord item) {
    final dev = _extractDeviceMap(item);
    final platform = dev['platform']?.toString().trim() ?? '';
    return platform.isNotEmpty ? platform : 'unknown';
  }

  String _telemetryDeviceModel(TelemetryRecord item) {
    final dev = _extractDeviceMap(item);
    final model = dev['device_model']?.toString().trim() ?? '';
    return model.isNotEmpty ? model : 'unknown';
  }

  List<String> _collectTelemetryModels(List<TelemetryRecord> records) {
    final models = <String>{};
    for (final item in records) {
      final platform = _telemetryPlatform(item);
      if (_selectedPlatform != 'all' &&
          platform.toLowerCase() != _selectedPlatform.toLowerCase()) {
        continue;
      }
      final model = _telemetryDeviceModel(item);
      if (model.isNotEmpty && model != 'unknown') {
        models.add(model);
      }
    }
    final sorted = models.toList()..sort();
    return ['all', ...sorted];
  }

  List<TelemetryRecord> _filterTelemetry(List<TelemetryRecord> records) {
    return records.where((item) {
      final platform = _telemetryPlatform(item);
      final model = _telemetryDeviceModel(item);

      final matchPlatform =
          _selectedPlatform == 'all' ||
          platform.toLowerCase() == _selectedPlatform.toLowerCase();
      final matchModel =
          _selectedDeviceModel == 'all' ||
          model.toLowerCase() == _selectedDeviceModel.toLowerCase();

      return matchPlatform && matchModel;
    }).toList();
  }

  String _eventPlatform(AnalyticsEventRecord ev) {
    final fromDevice = ev.device['platform']?.toString();
    if (fromDevice != null && fromDevice.isNotEmpty) return fromDevice;
    final fromParams = ev.params['device_platform']?.toString();
    if (fromParams != null && fromParams.isNotEmpty) return fromParams;
    return 'unknown';
  }

  String _eventDeviceModel(AnalyticsEventRecord ev) {
    final fromDevice = ev.device['device_model']?.toString();
    if (fromDevice != null && fromDevice.isNotEmpty) return fromDevice;
    final fromParams = ev.params['device_model']?.toString();
    if (fromParams != null && fromParams.isNotEmpty) return fromParams;
    return 'unknown';
  }

  List<String> _collectDeviceModels(List<AnalyticsEventRecord> events) {
    final models = <String>{};
    for (final ev in events) {
      final platform = _eventPlatform(ev);
      if (_selectedPlatform != 'all' &&
          platform.toLowerCase() != _selectedPlatform.toLowerCase()) {
        continue;
      }
      final model = _eventDeviceModel(ev);
      if (model.isNotEmpty && model != 'unknown') {
        models.add(model);
      }
    }
    final sorted = models.toList()..sort();
    return ['all', ...sorted];
  }

  List<AnalyticsEventRecord> _filterAnalytics(
    List<AnalyticsEventRecord> events,
  ) {
    return events.where((ev) {
      final platform = _eventPlatform(ev);
      final model = _eventDeviceModel(ev);

      final matchPlatform =
          _selectedPlatform == 'all' ||
          platform.toLowerCase() == _selectedPlatform.toLowerCase();
      final matchModel =
          _selectedDeviceModel == 'all' ||
          model.toLowerCase() == _selectedDeviceModel.toLowerCase();

      return matchPlatform && matchModel;
    }).toList();
  }

  Widget _buildPlatformAndModelFilterSection(
    List<String> modelOptions,
    String activeModel,
  ) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: _showFilterChips
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: _platformFilters.map((p) {
                      final key = p['key']!;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p['label']!),
                          selected: _selectedPlatform == key,
                          onSelected: (_) {
                            setState(() {
                              _selectedPlatform = key;
                              _selectedDeviceModel = 'all';
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (modelOptions.length > 1)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    child: Row(
                      children: modelOptions.map((model) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(model == 'all' ? 'Semua Model' : model),
                            selected: activeModel == model,
                            onSelected: (_) {
                              setState(() => _selectedDeviceModel = model);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            )
          : const SizedBox.shrink(),
    );
  }

  Future<String> downloadTelemetryFile({
    required String fileName,
    required String content,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(content, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/plain')],
          subject: fileName,
          text: 'Laporan telemetri: $fileName',
        ),
      );
      return 'Siap dibagikan: $fileName';
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: content));
      return 'Gagal membuka share sheet, detail disalin ke clipboard.';
    }
  }

  Future<void> _exportMassJson() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final fileName = await _unifiedService.shareTelemetryExport(
        app: _resolveFilter(_selectedAppKey),
        screen: 'matrix_monitor_body',
        limit: 50,
        onShare: (fileName, content, mimeType, subject) async {
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/$fileName');
          await file.writeAsString(content, flush: true);

          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(file.path, mimeType: 'text/plain')],
              subject: fileName,
              text: 'Laporan telemetri: $fileName',
            ),
          );
        },
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Export JSON siap dibagikan: $fileName')),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengekspor JSON: $e')),
      );
    }
  }

  Future<void> _handleDownload({
    required BuildContext dialogContext,
    required String appKey,
    required String category,
    required String recordId,
    required String content,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (Navigator.of(dialogContext).canPop()) {
      Navigator.of(dialogContext).pop();
    }

    appKey.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    recordId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeApp = appKey.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeCategory = category.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeId = recordId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'telemetry_${safeApp}_${safeCategory}_$safeId.txt';

    try {
      final resultMsg = await downloadTelemetryFile(
        fileName: fileName,
        content: content,
      );
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(resultMsg)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengunduh/membagikan file: $e')),
      );
    }
  }

  Widget _buildAnalyticsBody() {
    return StreamBuilder<List<AnalyticsEventRecord>>(
      stream: _analyticsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Gagal memuat analytics: ${snapshot.error}'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allEvents = snapshot.data ?? const <AnalyticsEventRecord>[];
        final modelOptions = _collectDeviceModels(allEvents);
        final activeModel = modelOptions.contains(_selectedDeviceModel)
            ? _selectedDeviceModel
            : 'all';
        final filtered = _filterAnalytics(allEvents);

        return Column(
          children: [
            _buildPlatformAndModelFilterSection(modelOptions, activeModel),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text('Belum ada event analytics sesuai filter'),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final ev = filtered[index];
                        final platform = _eventPlatform(ev);
                        final model = _eventDeviceModel(ev);
                        final timeText = ev.dateTime.toLocal().toString();

                        return ListTile(
                          leading: const Icon(Icons.analytics_outlined),
                          title: Text(ev.eventName),
                          subtitle: Text(
                            '${ev.appLabel} • $platform • $model\n$timeText',
                          ),
                          isThreeLine: true,
                          onTap: () {
                            final analyticsDetail =
                                'App: ${ev.appLabel} (${ev.appKey})\n'
                                'Event: ${ev.eventName}\n'
                                'Timestamp: $timeText\n'
                                'UID: ${ev.uid}\n'
                                'Platform: $platform\n'
                                'Model: $model\n'
                                'Device: ${ev.device}\n'
                                'Params: ${ev.params}';

                            showDialog<void>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: Text(ev.eventName),
                                content: SingleChildScrollView(
                                  child: SelectableText(analyticsDetail),
                                ),
                                actions: [
                                  TextButton.icon(
                                    onPressed: () => _handleDownload(
                                      appKey: ev.appKey,
                                      category: 'analytics_${ev.eventName}',
                                      recordId: ev.id,
                                      content: analyticsDetail,
                                      dialogContext: dialogContext,
                                    ),
                                    icon: const Icon(Icons.download_rounded),
                                    label: const Text('Download'),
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
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTelemetryBody() {
    final isLog = _mode == _MonitorMode.logs;

    return StreamBuilder<List<TelemetryRecord>>(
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

        final allRecords = snapshot.data ?? const <TelemetryRecord>[];
        final modelOptions = _collectTelemetryModels(allRecords);
        final activeModel = modelOptions.contains(_selectedDeviceModel)
            ? _selectedDeviceModel
            : 'all';
        final records = _filterTelemetry(allRecords);

        return Column(
          children: [
            _buildPlatformAndModelFilterSection(modelOptions, activeModel),
            Expanded(
              child: records.isEmpty
                  ? Center(
                      child: Text(
                        isLog
                            ? 'Belum ada log aktivitas'
                            : 'Belum ada laporan crash',
                      ),
                    )
                  : ListView.separated(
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
                            isLog ? Icons.info_outline : Icons.bug_report,
                            color: isFatalOrError
                                ? Colors.red
                                : Colors.blueGrey,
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
                          trailing: _canDeleteTelemetry
                              ? IconButton(
                                  tooltip: 'Tandai diperbaiki & hapus',
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    color: Colors.green,
                                  ),
                                  onPressed: () => _deleteSingleRecord(item),
                                )
                              : null,
                          onTap: () {
                            final telemetryDetail =
                                'App: ${item.appLabel} (${item.appKey})\n'
                                'Level: ${item.level.toUpperCase()}\n'
                                'Timestamp: $timeText\n'
                                'Message: ${item.message}\n'
                                'Error: ${item.error ?? "-"}\n'
                                'Route: ${item.route ?? "-"}\n'
                                'UID: ${item.uid ?? "-"}\n'
                                'Device:\n$deviceDetailsText\n\n'
                                'StackTrace:\n${item.stackTrace ?? "-"}';

                            showDialog<void>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: Text('${item.appLabel} (${item.level})'),
                                content: SingleChildScrollView(
                                  child: SelectableText(telemetryDetail),
                                ),
                                actions: [
                                  TextButton.icon(
                                    onPressed: () => _handleDownload(
                                      appKey: item.appKey,
                                      category: item.level,
                                      recordId: item.id,
                                      content: telemetryDetail,
                                      dialogContext: dialogContext,
                                    ),
                                    icon: const Icon(Icons.download_rounded),
                                    label: const Text('Download'),
                                  ),
                                  if (_canDeleteTelemetry)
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
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingAccess) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_hasMonitorAccess) {
      return Center(
        child: Text(
          _accessDeniedMessage ?? 'Anda tidak memiliki akses monitor.',
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: SegmentedButton<_MonitorMode>(
                  segments: const [
                    ButtonSegment(
                      value: _MonitorMode.crashes,
                      icon: Icon(Icons.bug_report_outlined),
                      label: Text(
                        'Crashes',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: _MonitorMode.logs,
                      icon: Icon(Icons.receipt_long_outlined),
                      label: Text(
                        'Logs',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: _MonitorMode.analytics,
                      icon: Icon(Icons.analytics_outlined),
                      label: Text(
                        'Analytics',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selection) =>
                      _onModeChanged(selection.first),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: _showFilterChips
                    ? 'Sembunyikan filter'
                    : 'Tampilkan filter',
                icon: Icon(
                  _showFilterChips ? Icons.filter_list_off : Icons.filter_list,
                ),
                onPressed: () {
                  setState(() => _showFilterChips = !_showFilterChips);
                },
              ),
              IconButton(
                tooltip: 'Export & bagikan JSON (50 log terbaru)',
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: _exportMassJson,
              ),
              if (_canDeleteTelemetry) ...[
                IconButton(
                  tooltip: 'Hapus semua pada filter ini',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: _mode == _MonitorMode.analytics
                      ? null
                      : _confirmClearAll,
                ),
              ],
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: _showFilterChips
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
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
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: _mode == _MonitorMode.analytics
              ? _buildAnalyticsBody()
              : _buildTelemetryBody(),
        ),
      ],
    );
  }
}
