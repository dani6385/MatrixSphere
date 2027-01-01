import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/management_data.dart';
import 'data/management_service.dart';
import 'management_detail_screen.dart';
import 'widgets/management_appbar.dart';
import 'widgets/management_body.dart';

/// Halaman modular **Daftar Pekerja** (mode **List** / **Grid** + `photoUrl`).
/// - Tanpa `initialTargetUid`: menampilkan daftar pekerja (Matrix atau Seller `shopId`).
/// - Dengan `initialTargetUid` (atau saat mengetuk kartu pekerja): membuka [ManagementDetailScreen].
class ManagementScreen extends StatefulWidget {
  final String? initialTargetUid;
  final String? initialShopId;
  final MatrixAppSource appSource;

  const ManagementScreen({
    super.key,
    this.initialTargetUid,
    this.initialShopId,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final TextEditingController _searchController = TextEditingController();

  bool get _allowMatrixScope =>
      widget.appSource != MatrixAppSource.sellerSphere;

  bool get _isDirectDetailMode =>
      (widget.initialTargetUid ?? '').trim().isNotEmpty;

  ManagementViewMode _viewMode = ManagementViewMode.list;
  bool _onlyActive = true;
  bool _isLoading = true;
  bool _isBusy = false;
  bool _canRecruitWorker = false;
  String? _errorMessage;
  List<WorkerDirectoryItem> _workers = const <WorkerDirectoryItem>[];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    if (!_isDirectDetailMode) {
      _unifiedService.setCurrentRoute('/management');
      unawaited(
        _unifiedService
            .logScreenView(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              screenName: 'management_directory_screen',
              screenClass: 'ManagementScreen',
            )
            .catchError((_) {}),
      );
      unawaited(_loadWorkers());
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadWorkers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ManagementService.loadDirectory(
        allowMatrixScope: _allowMatrixScope,
        initialShopId: widget.initialShopId,
      );
      if (!mounted) return;
      setState(() {
        _workers = result.workers;
        _canRecruitWorker = result.canRecruit;
        _isLoading = false;
      });
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordCrash(
              app: widget.appSource,
              error: e,
              stackTrace: st,
              reason: 'Gagal memuat daftar pekerja di ManagementScreen',
              fatal: false,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar pekerja: $e';
      });
    }
  }

  Future<void> _openWorkerDetail({
    required String uid,
    String? shopId,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ManagementDetailScreen(
          initialTargetUid: uid,
          initialShopId: _allowMatrixScope ? null : shopId,
          appSource: widget.appSource,
        ),
      ),
    );
    if (mounted) unawaited(_loadWorkers());
  }

  Future<void> _handleAddWorker() async {
    if (!_canRecruitWorker) {
      showCenterSnackBar(
        context,
        _allowMatrixScope
            ? 'Hanya Owner Matrix (Divisi 19) yang dapat merekrut pekerja.'
            : 'Hanya Owner shopId (Divisi 19) yang dapat merekrut pekerja.',
        isError: true,
      );
      return;
    }

    final controller = TextEditingController();
    final rawPayload = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tambah Pekerja via UID / QR'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'UID atau JSON QR',
            hintText: '{"uid":"...","shopId":"SHOP_001"}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (rawPayload == null || rawPayload.trim().isEmpty || !mounted) return;
    final parsed = parseUserQrPayload(rawPayload);
    final uid = parsed?.uid ?? '';
    if (uid.isEmpty) {
      showCenterSnackBar(
        context,
        'Payload tidak memuat UID yang valid.',
        isError: true,
      );
      return;
    }

    final shopId = (parsed?.shopId?.isNotEmpty ?? false)
        ? parsed!.shopId!
        : (widget.initialShopId ?? '').trim();

    setState(() => _isBusy = true);
    try {
      await ManagementService.recruitWorker(
        uid: uid,
        allowMatrixScope: _allowMatrixScope,
        shopId: shopId,
      );
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Pekerja ($uid) berhasil ditambahkan.',
        isSuccess: true,
      );
      await _loadWorkers();
      if (!mounted) return;
      await _openWorkerDetail(uid: uid, shopId: shopId);
    } catch (e) {
      if (!mounted) return;
      showCenterSnackBar(context, 'Gagal menambah pekerja: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isDirectDetailMode) {
      return ManagementDetailScreen(
        initialTargetUid: widget.initialTargetUid!,
        initialShopId: widget.initialShopId,
        appSource: widget.appSource,
      );
    }

    return Scaffold(
      appBar: ManagementAppBar(
        title: _allowMatrixScope ? 'Daftar Pekerja Matrix' : 'Daftar Pekerja',
        subtitle: _viewMode == ManagementViewMode.list
            ? 'Tampilan List'
            : 'Tampilan Grid',
        isBusy: _isLoading || _isBusy,
        canExportTelemetry: false,
        viewMode: _viewMode,
        onViewModeChanged: (mode) => setState(() => _viewMode = mode),
        showScanQr: _canRecruitWorker,
        onScanQr: () => unawaited(_handleAddWorker()),
        onRefresh: () => unawaited(_loadWorkers()),
      ),
      body: ManagementDirectoryBody(
        workers: _workers,
        viewMode: _viewMode,
        onViewModeChanged: (mode) => setState(() => _viewMode = mode),
        isLoading: _isLoading,
        isBusy: _isBusy,
        canRecruitWorker: _canRecruitWorker,
        errorMessage: _errorMessage,
        searchController: _searchController,
        onlyActive: _onlyActive,
        onOnlyActiveChanged: (val) => setState(() => _onlyActive = val),
        onRefresh: _loadWorkers,
        onScanQrAddWorker: () => unawaited(_handleAddWorker()),
        onWorkerTap: (worker) => unawaited(
          _openWorkerDetail(uid: worker.uid, shopId: worker.shopOrDivision),
        ),
      ),
    );
  }
}
