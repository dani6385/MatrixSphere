import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/wallet/data/wallet_data.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/transaction_history_appbar.dart';
import 'widgets/transaction_history_body.dart';

/// Halaman riwayat transaksi / pesanan:
/// - Jika [shopId] diisi → membaca pesanan toko `orders/$shopId` (mode Seller).
/// - Jika [shopId] kosong → membaca pesanan pembeli `shop_orders/$uid`.
class TransactionHistoryScreen extends StatefulWidget {
  final String? targetUid;
  final String? shopId;
  final MatrixAppSource appSource;

  const TransactionHistoryScreen({
    super.key,
    this.targetUid,
    this.shopId,
    this.appSource = MatrixAppSource.shopSphere,
  });

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<TransactionHistoryItem> _items = const <TransactionHistoryItem>[];
  TransactionHistoryStatus _selectedFilter = TransactionHistoryStatus.all;
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;

  String get _cleanShopId => (widget.shopId ?? '').trim();

  String get _resolvedUid => (widget.targetUid?.trim().isNotEmpty ?? false)
      ? widget.targetUid!.trim()
      : (FirebaseAuth.instance.currentUser?.uid ?? '');

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/history/transactions');
    unawaited(_loadHistory());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

    final path = _cleanShopId.isNotEmpty
        ? 'orders/$_cleanShopId'
        : (_resolvedUid.isNotEmpty ? 'shop_orders/$_resolvedUid' : '');

    if (path.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'UID pengguna atau shopId tidak ditemukan.';
      });
      return;
    }

    try {
      final raw = await rtdbService.getMap(path);
      final parsed = <TransactionHistoryItem>[];

      if (raw != null) {
        raw.forEach((key, value) {
          if (value is! Map) return;
          final rawStatus = (value['status'] ?? 'pending').toString().trim();
          final shopId =
              (value['shopId'] ?? (_cleanShopId.isNotEmpty ? _cleanShopId : null))
                  ?.toString()
                  .trim();
          final code = (value['code'] ?? value['orderCode'] ?? key)
              .toString()
              .trim();
          final title =
              (value['title'] ??
                      value['summary'] ??
                      (shopId != null && shopId.isNotEmpty
                          ? 'Toko $shopId'
                          : 'Pesanan'))
                  .toString()
                  .trim();

          parsed.add(
            TransactionHistoryItem(
              id: key.toString(),
              code: code,
              title: title,
              totalAmount: _parseNum(value['totalAmount'] ?? value['total']),
              status: TransactionHistoryStatus.fromRaw(rawStatus),
              rawStatus: rawStatus,
              shopId: shopId,
              timestampMs: _parseTimestamp(
                value['updatedAt'] ?? value['createdAt'] ?? value['timestamp'],
              ),
            ),
          );
        });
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
        _errorMessage = 'Gagal memuat riwayat transaksi: $e';
      });
    }
  }

  void _showDetail(TransactionHistoryItem item) {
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
                item.code,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text('Keterangan: ${item.title}'),
              Text('Total: ${WalletData.formatRupiah(item.totalAmount)}'),
              Text('Status: ${item.status.label} (${item.rawStatus})'),
              if (item.shopId != null && item.shopId!.isNotEmpty)
                Text('Shop ID: ${item.shopId}'),
              Text(
                'Waktu: ${WalletData.formatTimestamp(item.timestampMs > 0 ? item.timestampMs : null)}',
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TransactionHistoryAppBar(
        subtitle: _cleanShopId.isNotEmpty
            ? 'Toko: $_cleanShopId'
            : widget.appSource.label,
        isBusy: _isLoading,
        onRefresh: () => unawaited(_loadHistory()),
      ),
      body: TransactionHistoryBody(
        items: _items,
        selectedFilter: _selectedFilter,
        searchQuery: _searchQuery,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        searchController: _searchController,
        onSearchChanged: (v) => setState(() => _searchQuery = v),
        onFilterChanged: (f) => setState(() => _selectedFilter = f),
        onRefresh: _loadHistory,
        onTapItem: _showDetail,
      ),
    );
  }
}
