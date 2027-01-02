import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/wallet_data.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/wallet_history_appbar.dart';
import 'widgets/wallet_history_body.dart';

/// Halaman riwayat mutasi saldo & pengajuan top up dari RTDB
/// (`wallets/$uid/transactions` & `wallets/$uid/topup_requests`).
class WalletHistoryScreen extends StatefulWidget {
  final String? targetUid;
  final MatrixAppSource appSource;

  const WalletHistoryScreen({
    super.key,
    this.targetUid,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<WalletHistoryScreen> createState() => _WalletHistoryScreenState();
}

class _WalletHistoryScreenState extends State<WalletHistoryScreen> {
  List<WalletTransactionItem> _items = const <WalletTransactionItem>[];
  String _currency = 'IDR';
  WalletHistoryFilter _selectedFilter = WalletHistoryFilter.all;
  bool _isLoading = true;
  String? _errorMessage;
  String _resolvedUid = '';

  @override
  void initState() {
    super.initState();
    _resolvedUid = (widget.targetUid?.trim().isNotEmpty ?? false)
        ? widget.targetUid!.trim()
        : (FirebaseAuth.instance.currentUser?.uid ?? '');
    UnifiedService.instance.setCurrentRoute('/history/wallet');
    unawaited(_loadHistory());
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
      final walletMap = await rtdbService.getMap('wallets/$_resolvedUid');
      final rawCurrency = walletMap?['currency']?.toString().trim();
      final currency = (rawCurrency != null && rawCurrency.isNotEmpty)
          ? rawCurrency.toUpperCase()
          : 'IDR';

      final parsed = <WalletTransactionItem>[];
      void collect(Object? node, {required bool isTopupRequest}) {
        if (node is! Map) return;
        node.forEach((key, value) {
          if (value is Map) {
            parsed.add(
              WalletTransactionItem.fromMap(
                id: key.toString(),
                map: value,
                isTopupRequest: isTopupRequest,
              ),
            );
          }
        });
      }

      collect(walletMap?['transactions'], isTopupRequest: false);
      collect(walletMap?['topup_requests'], isTopupRequest: true);

      parsed.sort((a, b) => (b.createdAtMs ?? 0).compareTo(a.createdAtMs ?? 0));
      if (!mounted) return;
      setState(() {
        _currency = currency;
        _items = parsed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat riwayat dompet: $e';
      });
    }
  }

  void _showDetail(WalletTransactionItem item) {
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
                item.description,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text('ID: ${item.id}'),
              Text(
                'Jenis: ${item.isTopupRequest ? 'Pengajuan Top Up' : item.type.toUpperCase()}',
              ),
              Text(
                'Nominal: ${WalletData.formatRupiah(item.amount, currency: _currency)}',
              ),
              Text('Status: ${WalletData.statusLabel(item.status)}'),
              if (item.methodLabel != null && item.methodLabel!.isNotEmpty)
                Text('Metode: ${item.methodLabel}'),
              Text('Waktu: ${WalletData.formatTimestamp(item.createdAtMs)}'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: WalletHistoryAppBar(
        subtitle: widget.appSource.label,
        isBusy: _isLoading,
        onRefresh: () => unawaited(_loadHistory()),
      ),
      body: WalletHistoryBody(
        items: _items,
        currency: _currency,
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
