import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'data/logger_service.dart';
import 'widgets/logger_appbar.dart';
import 'widgets/logger_body.dart';

export 'data/logger_service.dart' show LoggerScope;

/// Layar audit/logger interaksi UID yang dapat dipakai oleh:
/// - **Matrix Sphere** (`LoggerScope.matrix`): Approval (D9), Pelanggaran (D8),
///   dan Komplain seller yang belum ditindaklanjuti (D7).
/// - **Seller Sphere** (`LoggerScope.seller`, wajib [shopId]): siapa pekerja
///   toko yang mengambil/memproses orderan pembeli serta komplain toko.
class LoggerScreen extends StatefulWidget {
  final LoggerScope scope;
  final String? shopId;

  const LoggerScreen({
    super.key,
    this.scope = LoggerScope.matrix,
    this.shopId,
  });

  @override
  State<LoggerScreen> createState() => _LoggerScreenState();
}

class _LoggerScreenState extends State<LoggerScreen> {
  LoggerLoadResult? _data;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute(
      widget.scope == LoggerScope.seller ? '/seller/logger' : '/logger',
    );
    unawaited(_loadData());
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await LoggerService.loadAll(
        scope: widget.scope,
        shopId: widget.shopId,
      );
      if (!mounted) return;
      setState(() {
        _data = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = FirebaseErrorMapper.toMessage(
          e,
          fallback: 'Gagal memuat data logger aktivitas UID.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalLogs = _data?.entries.length ?? 0;
    final totalUids = _data?.summaries.length ?? 0;
    final isSeller = widget.scope == LoggerScope.seller;
    final shopLabel = widget.shopId?.trim() ?? '';

    return Scaffold(
      appBar: LoggerAppBar(
        title: isSeller ? 'Logger Order & Komplain' : 'Logger Aktivitas',
        subtitle: _data == null
            ? 'Memuat data RTDB...'
            : isSeller && shopLabel.isNotEmpty
            ? 'Toko: $shopLabel • $totalUids pekerja • $totalLogs aktivitas'
            : '$totalUids pengguna • $totalLogs aktivitas',
        isBusy: _isLoading,
        onRefresh: () => unawaited(_loadData()),
      ),
      body: LoggerBody(
        scope: widget.scope,
        data: _data,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onRefresh: _loadData,
      ),
    );
  }
}
