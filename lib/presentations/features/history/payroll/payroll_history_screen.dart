import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/wallet_data.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/payroll_history_appbar.dart';
import 'widgets/payroll_history_body.dart';

/// Halaman riwayat penggajian pekerja Matrix dari RTDB (`matrix_payroll/$uid`).
class PayrollHistoryScreen extends StatefulWidget {
  final String? targetUid;
  final MatrixAppSource appSource;

  const PayrollHistoryScreen({
    super.key,
    this.targetUid,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<PayrollHistoryScreen> createState() => _PayrollHistoryScreenState();
}

class _PayrollHistoryScreenState extends State<PayrollHistoryScreen> {
  List<PayrollHistoryItem> _items = const <PayrollHistoryItem>[];
  PayrollHistoryStatus _selectedFilter = PayrollHistoryStatus.all;
  bool _isLoading = true;
  String? _errorMessage;
  String _resolvedUid = '';

  @override
  void initState() {
    super.initState();
    _resolvedUid = (widget.targetUid?.trim().isNotEmpty ?? false)
        ? widget.targetUid!.trim()
        : (FirebaseAuth.instance.currentUser?.uid ?? '');
    UnifiedService.instance.setCurrentRoute('/history/payroll');
    unawaited(_loadHistory());
  }

  num _parseNum(Object? raw) {
    return switch (raw) {
      num n => n,
      String s => num.tryParse(s.trim()) ?? 0,
      _ => 0,
    };
  }

  int _parseTimestamp(Object? raw) {
    return switch (raw) {
      int i => i,
      num n => n.toInt(),
      String s =>
        int.tryParse(s.trim()) ??
            DateTime.tryParse(s.trim())?.millisecondsSinceEpoch ??
            0,
      _ => 0,
    };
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
      final raw = await rtdbService.getMap('matrix_payroll/$_resolvedUid');
      final parsed = <PayrollHistoryItem>[];

      if (raw != null && raw.isNotEmpty) {
        final looksLikeSingleRecord =
            raw.containsKey('netSalary') ||
            raw.containsKey('amount') ||
            raw.containsKey('status');

        if (looksLikeSingleRecord) {
          parsed.add(_toItem(_resolvedUid, raw));
        } else {
          raw.forEach((key, value) {
            if (value is Map) {
              parsed.add(_toItem(key.toString(), value));
            }
          });
        }
      }

      parsed.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
      if (!mounted) return;
      setState(() {
        _items = parsed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat riwayat penggajian: $e';
      });
    }
  }

  PayrollHistoryItem _toItem(String id, Map<dynamic, dynamic> map) {
    return PayrollHistoryItem(
      id: id,
      periodLabel: (map['period'] ?? map['month'] ?? 'Slip $id')
          .toString()
          .trim(),
      amount: _parseNum(map['netSalary'] ?? map['amount']),
      status: PayrollHistoryStatus.fromRaw(map['status']?.toString()),
      verifiedByUid: map['verifiedByUid']?.toString().trim(),
      approvedByUid: map['approvedByUid']?.toString().trim(),
      disbursedByUid: map['disbursedByUid']?.toString().trim(),
      note: map['note']?.toString().trim(),
      timestampMs: _parseTimestamp(
        map['paidAt'] ?? map['approvedAt'] ?? map['updatedAt'] ?? map['createdAt'],
      ),
    );
  }

  void _showDetail(PayrollHistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.periodLabel,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text('Nominal: ${WalletData.formatRupiah(item.amount)}'),
              Text('Status: ${item.status.label}'),
              Text(
                'Waktu: ${WalletData.formatTimestamp(item.timestampMs > 0 ? item.timestampMs : null)}',
              ),
              if (item.verifiedByUid != null && item.verifiedByUid!.isNotEmpty)
                Text('Diverifikasi (D10): ${item.verifiedByUid}'),
              if (item.approvedByUid != null && item.approvedByUid!.isNotEmpty)
                Text('Disetujui (D19): ${item.approvedByUid}'),
              if (item.disbursedByUid != null &&
                  item.disbursedByUid!.isNotEmpty)
                Text('Dibayarkan (D11): ${item.disbursedByUid}'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PayrollHistoryAppBar(
        subtitle: _resolvedUid.isEmpty ? null : 'UID: $_resolvedUid',
        isBusy: _isLoading,
        onRefresh: () => unawaited(_loadHistory()),
      ),
      body: PayrollHistoryBody(
        items: _items,
        selectedFilter: _selectedFilter,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onFilterChanged: (f) => setState(() => _selectedFilter = f),
        onRefresh: _loadHistory,
        onTapItem: _showDetail,
      ),
    );
  }
}
