import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/approval_history_appbar.dart';
import 'widgets/approval_history_body.dart';

/// Halaman riwayat approval toko dari RTDB (`approvals/shops/$shopId/history`
/// atau seluruh `approvals/shops` untuk Matrix Sphere).
class ApprovalHistoryScreen extends StatefulWidget {
  final String? shopId;
  final MatrixAppSource appSource;

  const ApprovalHistoryScreen({
    super.key,
    this.shopId,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<ApprovalHistoryScreen> createState() => _ApprovalHistoryScreenState();
}

class _ApprovalHistoryScreenState extends State<ApprovalHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<ApprovalHistoryItem> _items = const <ApprovalHistoryItem>[];
  ApprovalHistoryStatus _selectedFilter = ApprovalHistoryStatus.all;
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/history/approval');
    unawaited(_loadHistory());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

    try {
      final targetShop = (widget.shopId ?? '').trim();
      final results = <ApprovalHistoryItem>[];

      if (targetShop.isNotEmpty) {
        final shopMap = await rtdbService
            .getMap('shopId/$targetShop')
            .catchError((_) => null);
        final shopName =
            (shopMap?['name'] ?? shopMap?['shopName'] ?? 'Toko $targetShop')
                .toString()
                .trim();

        final historyMap = await rtdbService.getMap(
          'approvals/shops/$targetShop/history',
        );
        if (historyMap != null) {
          historyMap.forEach((key, value) {
            if (value is Map) {
              results.add(
                _toItem(
                  id: key.toString(),
                  shopId: targetShop,
                  shopName: shopName,
                  map: value,
                ),
              );
            }
          });
        }
      } else {
        final fetched = await Future.wait<Map<String, dynamic>?>([
          rtdbService.getMap('approvals/shops'),
          rtdbService.getMap('shopId').catchError((_) => null),
        ]);
        final approvalsRoot = fetched[0] ?? const <String, dynamic>{};
        final shopsRoot = fetched[1] ?? const <String, dynamic>{};

        approvalsRoot.forEach((shopId, wrapperRaw) {
          if (wrapperRaw is! Map) return;
          final shopMap = shopsRoot[shopId] is Map
              ? Map<String, dynamic>.from(shopsRoot[shopId] as Map)
              : null;
          final shopName =
              (shopMap?['name'] ?? shopMap?['shopName'] ?? 'Toko $shopId')
                  .toString()
                  .trim();

          final historyRaw = wrapperRaw['history'];
          if (historyRaw is Map && historyRaw.isNotEmpty) {
            historyRaw.forEach((approvalId, entryRaw) {
              if (entryRaw is Map) {
                results.add(
                  _toItem(
                    id: approvalId.toString(),
                    shopId: shopId,
                    shopName: shopName,
                    map: entryRaw,
                  ),
                );
              }
            });
          } else if (wrapperRaw['latestApproval'] is Map) {
            results.add(
              _toItem(
                id: 'latest_$shopId',
                shopId: shopId,
                shopName: shopName,
                map: wrapperRaw['latestApproval'] as Map,
              ),
            );
          }
        });
      }

      results.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
      if (!mounted) return;
      setState(() {
        _items = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat riwayat approval: $e';
      });
    }
  }

  ApprovalHistoryItem _toItem({
    required String id,
    required String shopId,
    required String shopName,
    required Map<dynamic, dynamic> map,
  }) {
    final rawStatus = (map['status'] ?? 'pending').toString().trim();
    return ApprovalHistoryItem(
      id: id,
      shopId: shopId,
      shopName: shopName,
      status: ApprovalHistoryStatus.fromRaw(rawStatus),
      rawStatus: rawStatus,
      ownerUid: map['ownerUid']?.toString().trim(),
      submittedByUid: map['submittedByUid']?.toString().trim(),
      approvedByUid: map['approvedByUid']?.toString().trim(),
      note: (map['note'] ?? map['reason'])?.toString().trim(),
      timestampMs: _parseTimestamp(
        map['approvedAt'] ?? map['submittedAt'] ?? map['updatedAt'],
      ),
    );
  }

  void _showDetail(ApprovalHistoryItem item) {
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
                '${item.shopName} (${item.shopId})',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text('ID Approval: ${item.id}'),
              Text('Status: ${item.status.label} (${item.rawStatus})'),
              Text('Waktu: ${item.formattedTime}'),
              if (item.ownerUid != null && item.ownerUid!.isNotEmpty)
                Text('Owner UID: ${item.ownerUid}'),
              if (item.submittedByUid != null &&
                  item.submittedByUid!.isNotEmpty)
                Text('Diajukan Oleh: ${item.submittedByUid}'),
              if (item.approvedByUid != null && item.approvedByUid!.isNotEmpty)
                Text('Disetujui/Ditolak Oleh: ${item.approvedByUid}'),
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
    final targetShop = (widget.shopId ?? '').trim();
    return Scaffold(
      appBar: ApprovalHistoryAppBar(
        subtitle: targetShop.isNotEmpty
            ? 'Toko: $targetShop'
            : widget.appSource.label,
        isBusy: _isLoading,
        onRefresh: () => unawaited(_loadHistory()),
      ),
      body: ApprovalHistoryBody(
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
