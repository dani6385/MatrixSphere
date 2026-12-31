import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:matrix_sphere/presentations/screens/monitors/data/monitor_data.dart';
import 'package:shared_services/shared_services.dart';

MonitorSeverity _mapSeverity(String level) {
  switch (level.toLowerCase()) {
    case 'fatal':
      return MonitorSeverity.fatal;
    case 'error':
      return MonitorSeverity.error;
    case 'warning':
      return MonitorSeverity.warning;
    default:
      return MonitorSeverity.info;
  }
}

MonitorTelemetryItem telemetryRecordToMonitorItem(TelemetryRecord r) {
  final rawDevice = r.extra['device'];
  final device = rawDevice is Map ? rawDevice : const <dynamic, dynamic>{};

  return MonitorTelemetryItem(
    id: r.id,
    appKey: r.appKey,
    appLabel: r.appLabel,
    severity: _mapSeverity(r.level),
    message: r.message,
    error: r.error,
    stackTrace: r.stackTrace,
    uid: r.uid,
    route: r.route,
    platform: (device['platform'] ?? 'unknown').toString(),
    deviceModel: (device['device_model'] ?? 'unknown').toString(),
    osVersion: (device['os_version'] ?? '-').toString(),
    timestamp: r.timestamp > 0
        ? DateTime.fromMillisecondsSinceEpoch(r.timestamp)
        : DateTime.now(),
  );
}

class MonitorBody extends StatefulWidget {
  final List<MonitorTelemetryItem> crashes;
  final List<MonitorTelemetryItem> logs;
  final List<MonitorAnalyticsItem> analytics;
  final String selectedAppKey;
  final String searchQuery;
  final bool canDeleteTelemetry;
  final ValueChanged<String> onSelectAppKey;
  final ValueChanged<MonitorTelemetryItem> onDeleteTelemetry;
  final VoidCallback onClearCurrentMode;
  final ValueChanged<int>? onCountsChanged;

  const MonitorBody({
    super.key,
    required this.crashes,
    required this.logs,
    required this.analytics,
    required this.selectedAppKey,
    this.searchQuery = '',
    this.canDeleteTelemetry = true,
    required this.onSelectAppKey,
    required this.onDeleteTelemetry,
    required this.onClearCurrentMode,
    this.onCountsChanged,
  });

  @override
  State<MonitorBody> createState() => _MonitorBodyState();
}

class _MonitorBodyState extends State<MonitorBody> {
  MonitorMode _mode = MonitorMode.crashes;
  String _selectedPlatform = 'all';
  String _selectedDeviceModel = 'all';
  bool _showFilterChips = false;

  List<MonitorTelemetryItem> get _activeTelemetry {
    final source = _mode == MonitorMode.logs ? widget.logs : widget.crashes;
    final q = widget.searchQuery.trim().toLowerCase();

    return source.where((item) {
      if (widget.selectedAppKey != 'all' &&
          item.appKey != widget.selectedAppKey) {
        return false;
      }
      if (_selectedPlatform != 'all' &&
          item.platform.toLowerCase() != _selectedPlatform) {
        return false;
      }
      if (_selectedDeviceModel != 'all' &&
          item.deviceModel != _selectedDeviceModel) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.message.toLowerCase().contains(q) ||
          item.appLabel.toLowerCase().contains(q) ||
          item.deviceModel.toLowerCase().contains(q) ||
          (item.route?.toLowerCase().contains(q) ?? false) ||
          (item.uid?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  List<MonitorAnalyticsItem> get _activeAnalytics {
    final q = widget.searchQuery.trim().toLowerCase();
    return widget.analytics.where((ev) {
      if (widget.selectedAppKey != 'all' && ev.appKey != widget.selectedAppKey) {
        return false;
      }
      if (_selectedPlatform != 'all' &&
          ev.platform.toLowerCase() != _selectedPlatform) {
        return false;
      }
      if (_selectedDeviceModel != 'all' &&
          ev.deviceModel != _selectedDeviceModel) {
        return false;
      }
      if (q.isEmpty) return true;
      return ev.eventName.toLowerCase().contains(q) ||
          ev.appLabel.toLowerCase().contains(q) ||
          ev.deviceModel.toLowerCase().contains(q);
    }).toList();
  }

  List<String> _collectModels() {
    final models = <String>{};
    if (_mode == MonitorMode.analytics) {
      for (final ev in widget.analytics) {
        if (_selectedPlatform == 'all' ||
            ev.platform.toLowerCase() == _selectedPlatform) {
          models.add(ev.deviceModel);
        }
      }
    } else {
      final list = _mode == MonitorMode.logs ? widget.logs : widget.crashes;
      for (final item in list) {
        if (_selectedPlatform == 'all' ||
            item.platform.toLowerCase() == _selectedPlatform) {
          models.add(item.deviceModel);
        }
      }
    }
    return ['all', ...models.toList()..sort()];
  }

  void _showTelemetryDialog(MonitorTelemetryItem item) {
    final detail = [
      'App: ${item.appLabel} (${item.appKey})',
      'Severity: ${item.severity.name.toUpperCase()}',
      'Timestamp: ${item.timestamp.toLocal()}',
      'Message: ${item.message}',
      'Error: ${item.error ?? '-'}',
      'Route: ${item.route ?? '-'}',
      'UID: ${item.uid ?? '-'}',
      'Device: ${item.platform} • ${item.deviceModel} (${item.osVersion})',
      'StackTrace: ${item.stackTrace ?? '-'}',
    ].join('\n');

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${item.appLabel} (${item.severity.name})'),
        content: SingleChildScrollView(child: SelectableText(detail)),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Salin'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: detail));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
            },
          ),
          if (widget.canDeleteTelemetry)
            TextButton.icon(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              label: const Text('Hapus (Mock)'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                widget.onDeleteTelemetry(item);
              },
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final modelOptions = _collectModels();
    final activeModel = modelOptions.contains(_selectedDeviceModel)
        ? _selectedDeviceModel
        : 'all';

    final telemetryList = _activeTelemetry;
    final analyticsList = _activeAnalytics;
    widget.onCountsChanged?.call(
      _mode == MonitorMode.analytics
          ? analyticsList.length
          : telemetryList.length,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<MonitorMode>(
                  segments: const [
                    ButtonSegment(
                      value: MonitorMode.crashes,
                      icon: Icon(Icons.bug_report_outlined),
                      label: Text('Crashes', overflow: TextOverflow.ellipsis),
                    ),
                    ButtonSegment(
                      value: MonitorMode.logs,
                      icon: Icon(Icons.receipt_long_outlined),
                      label: Text('Logs', overflow: TextOverflow.ellipsis),
                    ),
                    ButtonSegment(
                      value: MonitorMode.analytics,
                      icon: Icon(Icons.analytics_outlined),
                      label: Text('Analytics', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (sel) => setState(() {
                    _mode = sel.first;
                    _selectedDeviceModel = 'all';
                  }),
                ),
              ),
              IconButton(
                tooltip: _showFilterChips ? 'Sembunyikan filter' : 'Tampilkan filter',
                icon: Icon(
                  _showFilterChips ? Icons.filter_list_off : Icons.filter_list,
                ),
                onPressed: () =>
                    setState(() => _showFilterChips = !_showFilterChips),
              ),
              if (widget.canDeleteTelemetry)
                IconButton(
                  tooltip: 'Bersihkan mode aktif (Mock)',
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: _mode == MonitorMode.analytics
                      ? null
                      : widget.onClearCurrentMode,
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: !_showFilterChips
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Row(
                        children: [
                          for (final app in MonitorSeed.appFilters)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(app.label),
                                selected: widget.selectedAppKey == app.key,
                                onSelected: (_) =>
                                    widget.onSelectAppKey(app.key),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                      child: Row(
                        children: [
                          for (final p in MonitorSeed.platformFilters)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(p == 'all' ? 'Semua Platform' : p),
                                selected: _selectedPlatform == p,
                                onSelected: (_) => setState(() {
                                  _selectedPlatform = p;
                                  _selectedDeviceModel = 'all';
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (modelOptions.length > 1)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Row(
                          children: [
                            for (final model in modelOptions)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(
                                    model == 'all' ? 'Semua Model' : model,
                                  ),
                                  selected: activeModel == model,
                                  onSelected: (_) => setState(
                                    () => _selectedDeviceModel = model,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        Expanded(
          child: _mode == MonitorMode.analytics
              ? (analyticsList.isEmpty
                  ? const Center(child: Text('Belum ada event analytics mock.'))
                  : ListView.separated(
                      padding: EdgeInsets.only(
                        bottom: 110 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      itemCount: analyticsList.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final ev = analyticsList[i];
                        return ListTile(
                          leading: const Icon(Icons.analytics_outlined),
                          title: Text(ev.eventName),
                          subtitle: Text(
                            '${ev.appLabel} • ${ev.platform} • ${ev.deviceModel}\n${ev.timestamp.toLocal()}',
                          ),
                          isThreeLine: true,
                        );
                      },
                    ))
              : (telemetryList.isEmpty
                  ? Center(
                      child: Text(
                        _mode == MonitorMode.logs
                            ? 'Belum ada log mock.'
                            : 'Belum ada crash mock.',
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.only(
                        bottom: 110 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      itemCount: telemetryList.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final item = telemetryList[i];
                        final isAlert = item.severity == MonitorSeverity.fatal ||
                            item.severity == MonitorSeverity.error;
                        return ListTile(
                          leading: Icon(
                            _mode == MonitorMode.logs
                                ? Icons.receipt_long_outlined
                                : Icons.bug_report_outlined,
                            color: isAlert ? scheme.error : Colors.orange,
                          ),
                          title: Text(
                            item.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${item.appLabel} • [${item.severity.name.toUpperCase()}] • ${item.platform} • ${item.deviceModel}',
                          ),
                          isThreeLine: true,
                          trailing: widget.canDeleteTelemetry
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    color: Colors.green,
                                  ),
                                  onPressed: () =>
                                      widget.onDeleteTelemetry(item),
                                )
                              : null,
                          onTap: () => _showTelemetryDialog(item),
                        );
                      },
                    )),
        ),
      ],
    );
  }
}
