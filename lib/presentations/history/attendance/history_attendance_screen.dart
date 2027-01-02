import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/history_attendance_appbar.dart';
import 'widgets/history_attendance_body.dart';

class HistoryAttendanceScreen extends StatefulWidget {
  final String? targetUid;
  final String attendancePath;
  final MatrixAppSource appSource;
  final bool canExport;

  const HistoryAttendanceScreen({
    super.key,
    this.targetUid,
    this.attendancePath = 'attendance/matrix',
    this.appSource = MatrixAppSource.matrixSphere,
    this.canExport = true,
  });

  @override
  State<HistoryAttendanceScreen> createState() =>
      _HistoryAttendanceScreenState();
}

class _HistoryAttendanceScreenState extends State<HistoryAttendanceScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;

  List<AttendanceHistoryItem> _items = const <AttendanceHistoryItem>[];
  AttendanceStatus _selectedFilter = AttendanceStatus.all;
  DateTime? _selectedMonth;
  bool _isLoading = true;
  bool _isExporting = false;
  String? _errorMessage;
  String _resolvedUid = '';

  @override
  void initState() {
    super.initState();
    _resolvedUid = (widget.targetUid?.trim().isNotEmpty ?? false)
        ? widget.targetUid!.trim()
        : (FirebaseAuth.instance.currentUser?.uid ?? '');

    _unifiedService.setCurrentRoute('/attendance/history');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'history_attendance_screen',
            screenClass: 'HistoryAttendanceScreen',
          )
          .then(
            (_) => _unifiedService.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message:
                  'Membuka HistoryAttendanceScreen (uid: ${_resolvedUid.isEmpty ? '-' : _resolvedUid})',
            ),
          )
          .catchError((_) {}),
    );

    unawaited(_loadHistory());
  }

  void _recordError(
    Object error,
    StackTrace stackTrace,
    String reason, {
    String eventName = 'attendance_history_error',
  }) {
    unawaited(
      _unifiedService
          .recordLog(
            app: widget.appSource,
            level: TelemetryLogLevel.error,
            message: '$reason: $error',
            error: error,
            stackTrace: stackTrace,
          )
          .then(
            (_) => _unifiedService.recordCrash(
              app: widget.appSource,
              error: error,
              stackTrace: stackTrace,
              reason: reason,
              fatal: false,
              extra: <String, dynamic>{
                'screen': 'history_attendance_screen',
                'target_uid': _resolvedUid,
              },
            ),
          )
          .then(
            (_) => _unifiedService.logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: eventName,
              params: <String, Object?>{
                'target_uid': _resolvedUid,
                'error': error.toString(),
              },
            ),
          )
          .catchError((_) {}),
    );
  }

  String _formatMonthSubtitle() {
    if (_selectedMonth == null) return 'Semua Bulan';
    const months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${months[_selectedMonth!.month - 1]} ${_selectedMonth!.year}';
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (_resolvedUid.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'UID pengguna tidak ditemukan.';
      });
      return;
    }

    try {
      final basePath = widget.attendancePath.trim().replaceAll(
        RegExp(r'/+$'),
        '',
      );
      final raw = await rtdbService.getMap('$basePath/$_resolvedUid');

      final parsed = <AttendanceHistoryItem>[];
      if (raw != null) {
        for (final entry in raw.entries) {
          final value = entry.value;
          if (value is! Map) continue;
          final map = Map<String, dynamic>.from(value);

          final dateLabel =
              (map['date'] ?? map['dateKey'] ?? map['dateLabel'] ?? entry.key)
                  .toString()
                  .trim();

          if (_selectedMonth != null) {
            final targetPrefix =
                '${_selectedMonth!.year.toString().padLeft(4, '0')}-${_selectedMonth!.month.toString().padLeft(2, '0')}';
            final rawDate =
                (map['date'] ?? map['dateKey'] ?? entry.key).toString();
            if (!rawDate.startsWith(targetPrefix)) continue;
          }

          final rawLocation =
              (map['location'] ?? map['site'] ?? map['address'] ?? '')
                  .toString()
                  .trim();
          final lat = map['latitude'];
          final lng = map['longitude'];
          final resolvedLocation = rawLocation.isNotEmpty
              ? rawLocation
              : (lat != null && lng != null ? '$lat, $lng' : '-');

          parsed.add(
            AttendanceHistoryItem(
              id: entry.key.toString(),
              dateLabel: dateLabel,
              checkInTime: (map['checkIn'] ?? map['checkInTime'] ?? '-')
                  .toString()
                  .trim(),
              checkOutTime: (map['checkOut'] ?? map['checkOutTime'] ?? '-')
                  .toString()
                  .trim(),
              location: resolvedLocation,
              status: AttendanceStatus.fromRaw(map['status']?.toString()),
              note: map['note']?.toString().trim(),
            ),
          );
        }
      }

      parsed.sort((a, b) => b.id.compareTo(a.id));

      if (!mounted) return;
      setState(() {
        _items = parsed;
        _isLoading = false;
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'attendance_history_loaded',
              params: <String, Object?>{
                'target_uid': _resolvedUid,
                'count': parsed.length,
              },
            )
            .catchError((_) {}),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.code == 'permission-denied'
            ? 'Anda tidak memiliki akses untuk melihat riwayat absensi ini.'
            : 'Gagal memuat riwayat absensi: ${e.message ?? e.code}';
      });
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal memuat riwayat absensi',
        eventName: 'attendance_history_load_failed',
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat riwayat absensi: $e';
      });
    }
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      helpText: 'Pilih Tanggal dalam Bulan yang Diinginkan',
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedMonth = DateTime(picked.year, picked.month);
    });
    unawaited(_loadHistory());
  }

  Future<void> _exportReport() async {
    if (!widget.canExport) return;
    setState(() => _isExporting = true);

    try {
      final payload = <String, dynamic>{
        'screen': 'history_attendance_screen',
        'uid': _resolvedUid,
        'month': _formatMonthSubtitle(),
        'filter': _selectedFilter.key,
        'items': _items
            .map(
              (e) => <String, dynamic>{
                'id': e.id,
                'date': e.dateLabel,
                'checkIn': e.checkInTime,
                'checkOut': e.checkOutTime,
                'location': e.location,
                'status': e.status.key,
                'note': e.note,
              },
            )
            .toList(),
      };

      final savedPath = await downloadTelemetryFile(
        fileName: 'attendance_history_${_resolvedUid.isEmpty ? 'user' : _resolvedUid}.json',
        content: const JsonEncoder.withIndent('  ').convert(payload),
      );

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'attendance_history_exported',
              params: <String, Object?>{
                'target_uid': _resolvedUid,
                'count': _items.length,
              },
            )
            .catchError((_) {}),
      );

      _showSnackBar('Laporan absensi disimpan: $savedPath');
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal ekspor laporan absensi',
        eventName: 'attendance_history_export_failed',
      );
      _showSnackBar('Gagal mengunduh laporan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showItemDetail(AttendanceHistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.dateLabel,
                style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text('Status: ${item.status.label}'),
              Text('Jam Masuk: ${item.checkInTime}'),
              Text('Jam Pulang: ${item.checkOutTime}'),
              Text('Lokasi: ${item.location}'),
              if (item.note != null && item.note!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Catatan: ${item.note}'),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HistoryAttendanceAppBar(
        title: 'Riwayat Absensi',
        subtitle: _formatMonthSubtitle(),
        isBusy: _isLoading || _isExporting,
        canExport: widget.canExport,
        onPickMonth: () => unawaited(_pickMonth()),
        onRefresh: () => unawaited(_loadHistory()),
        onExport: () => unawaited(_exportReport()),
      ),
      body: HistoryAttendanceBody(
        items: _items,
        selectedFilter: _selectedFilter,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onRefresh: _loadHistory,
        onFilterChanged: (filter) => setState(() => _selectedFilter = filter),
        onTapItem: _showItemDetail,
      ),
    );
  }
}
