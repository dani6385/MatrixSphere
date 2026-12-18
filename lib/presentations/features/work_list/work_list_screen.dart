import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_extractor.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/work_list_appbar.dart';
import 'widgets/work_list_body.dart';

/// Callback opsional untuk membuka halaman scanner QR (mis. `mobile_scanner`)
/// dan mengembalikan payload mentah hasil scan (JSON string, URL, atau UID).
typedef WorkQrScannerCallback = Future<String?> Function(BuildContext context);

class WorkListScreen extends StatefulWidget {
  final MatrixManagementRole actorRole;
  final MatrixAppSource appSource;
  final String? defaultShopId;
  final WorkQrScannerCallback? onScanQr;

  const WorkListScreen({
    super.key,
    this.actorRole = MatrixManagementRole.admin,
    this.appSource = MatrixAppSource.matrixSphere,
    this.defaultShopId,
    this.onScanQr,
  });

  @override
  State<WorkListScreen> createState() => _WorkListScreenState();
}

class _WorkListScreenState extends State<WorkListScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final TextEditingController _searchController = TextEditingController();

  late final ManagementRolePolicy _policy;

  List<WorkWorkerItem> _workers = const <WorkWorkerItem>[];
  bool _onlyActive = true;
  bool _isLoading = true;
  bool _isBusy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _policy = ManagementRolePolicy.fromRole(widget.actorRole);
    _searchController.addListener(_onSearchChanged);

    _unifiedService.setCurrentRoute('/work-list');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'work_list_screen',
            screenClass: 'WorkListScreen',
          )
          .then(
            (_) => _unifiedService.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message:
                  'Membuka WorkListScreen (actorRole: ${_policy.actorRole.key})',
            ),
          )
          .catchError((_) {}),
    );

    unawaited(_loadWorkers());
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

  void _recordError(
    Object error,
    StackTrace stackTrace,
    String reason, {
    String eventName = 'work_list_error',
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
                'screen': 'work_list_screen',
                'actor_role': _policy.actorRole.key,
              },
            ),
          )
          .then(
            (_) => _unifiedService.logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: eventName,
              params: <String, Object?>{
                'actor_role': _policy.actorRole.key,
                'error': error.toString(),
              },
            ),
          )
          .catchError((_) {}),
    );
  }

  Future<void> _loadWorkers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final byKey = <String, WorkWorkerItem>{};

      final matrixEmployees = await rtdbService.getMap('matrix/employees');
      if (matrixEmployees != null) {
        for (final entry in matrixEmployees.entries) {
          final value = entry.value;
          if (value is! Map) continue;
          final map = Map<String, dynamic>.from(value);
          final empId = entry.key.toString().trim();
          final uid = (map['uid'] ?? empId).toString().trim();
          if (uid.isEmpty) continue;

          final role = MatrixManagementRole.fromRaw(map['role']?.toString());
          final division =
              (map['division'] ?? map['department'] ?? 'Matrix')
                  .toString()
                  .trim();

          byKey['matrix:$empId'] = WorkWorkerItem(
            uid: uid,
            employeeId: empId,
            name: (map['name'] ?? map['displayName'] ?? '').toString().trim(),
            roleLabel: role.label,
            shopOrDivision: division.isEmpty ? 'Matrix' : division,
            active: map['active'] == true,
          );
        }
      }

      final shopId = (widget.defaultShopId ?? '').trim();
      if (shopId.isNotEmpty) {
        final sellerEmployees =
            await rtdbService.getMap('seller/$shopId/employees');
        if (sellerEmployees != null) {
          for (final entry in sellerEmployees.entries) {
            final value = entry.value;
            if (value is! Map) continue;
            final map = Map<String, dynamic>.from(value);
            final empId = entry.key.toString().trim();
            final uid = (map['uid'] ?? empId).toString().trim();
            if (uid.isEmpty) continue;

            byKey['seller:$shopId:$empId'] = WorkWorkerItem(
              uid: uid,
              employeeId: empId,
              name: (map['name'] ?? map['displayName'] ?? '').toString().trim(),
              roleLabel: (map['role'] ?? 'Seller Staff').toString().trim(),
              shopOrDivision: shopId,
              active: map['active'] == true,
              sellerStatusLabel: map['status']?.toString().trim(),
            );
          }
        }
      }

      final list = byKey.values.toList()
        ..sort((a, b) {
          final nameA = a.name.isNotEmpty ? a.name : a.uid;
          final nameB = b.name.isNotEmpty ? b.name : b.uid;
          return nameA.toLowerCase().compareTo(nameB.toLowerCase());
        });

      if (!mounted) return;
      setState(() {
        _workers = list;
        _isLoading = false;
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'work_list_loaded',
              params: <String, Object?>{
                'count': list.length,
                'shop_id': shopId,
              },
            )
            .catchError((_) {}),
      );
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal memuat daftar pekerja di WorkListScreen',
        eventName: 'work_list_load_failed',
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar pekerja: $e';
      });
    }
  }

  Map<String, String> _parseQrPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const <String, String>{};

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return <String, String>{
          'uid': (decoded['uid'] ?? '').toString().trim(),
          'employeeId':
              (decoded['employeeId'] ?? decoded['empId'] ?? '').toString().trim(),
          'shopId':
              (decoded['shopId'] ?? decoded['shop_id'] ?? '').toString().trim(),
          'name':
              (decoded['name'] ?? decoded['displayName'] ?? '').toString().trim(),
        };
      }
    } catch (_) {
      // Bukan JSON: perlakukan langsung sebagai UID.
    }

    return <String, String>{'uid': trimmed};
  }

  Future<void> _handleScanQrAddWorker() async {
    final canAdd =
        _policy.canApproveSeller || _policy.canEditMatrixMembership;
    if (!canAdd) {
      _showSnackBar('Role Anda tidak memiliki izin menambah pekerja.', isError: true);
      return;
    }

    String? rawPayload;
    if (widget.onScanQr != null) {
      rawPayload = await widget.onScanQr!(context);
    } else {
      rawPayload = await _showQrFallbackDialog();
    }

    if (rawPayload == null || rawPayload.trim().isEmpty || !mounted) return;

    final parsed = _parseQrPayload(rawPayload);
    final uid = parsed['uid'] ?? '';
    if (uid.isEmpty) {
      _showSnackBar('QR tidak memuat UID pekerja yang valid.', isError: true);
      return;
    }

    final shopId = (parsed['shopId']?.isNotEmpty ?? false)
        ? parsed['shopId']!
        : (widget.defaultShopId ?? '').trim();
    final empId = parsed['employeeId'] ?? '';
    final name = parsed['name'] ?? '';

    setState(() => _isBusy = true);
    try {
      final nowIso = DateTime.now().toIso8601String();
      await rtdbService.updateData('uid_access/$uid', <String, Object?>{
        'uid': uid,
        if (name.isNotEmpty) 'displayName': name,
        if (empId.isNotEmpty) 'matrixEmployeeId': empId,
        if (shopId.isNotEmpty) 'sellerShops/$shopId': true,
        'sellerApprovalStatus': SellerApprovalStatus.pending.key,
        'updatedAt': nowIso,
      });

      if (shopId.isNotEmpty) {
        final workerKey = empId.isNotEmpty ? empId : uid;
        await rtdbService.updateData('seller/$shopId/employees/$workerKey', <String, Object?>{
          'uid': uid,
          if (name.isNotEmpty) 'name': name,
          'active': true,
          'status': 'pending_qr',
          'updatedAt': nowIso,
        });
      }

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'worker_added_via_qr',
              params: <String, Object?>{
                'target_uid': uid,
                'shop_id': shopId,
                'actor_role': _policy.actorRole.key,
              },
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'workers',
                targetId: uid,
                summary: 'Tambah pekerja via scan QR',
                changes: <String, dynamic>{
                  'uid': uid,
                  'employeeId': empId,
                  'shopId': shopId,
                },
              ),
            )
            .catchError((_) {}),
      );

      if (!mounted) return;
      _showSnackBar('Pekerja ($uid) ditambahkan dari QR.');
      await _loadWorkers();

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ManagementScreen(
            initialTargetUid: uid,
            initialShopId: shopId.isEmpty ? null : shopId,
            actorRole: widget.actorRole,
            appSource: widget.appSource,
          ),
        ),
      );
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal menambah pekerja via scan QR',
        eventName: 'worker_qr_add_failed',
      );
      _showSnackBar('Gagal menambah pekerja: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<String?> _showQrFallbackDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Scan / Input Kode QR Pekerja'),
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
    return result;
  }

  void _openWorkerManagement(WorkWorkerItem worker) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManagementScreen(
          initialTargetUid: worker.uid,
          initialShopId: worker.shopOrDivision == '-'
              ? null
              : worker.shopOrDivision,
          actorRole: widget.actorRole,
          appSource: widget.appSource,
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canAddWorker =
        _policy.canApproveSeller || _policy.canEditMatrixMembership;

    return Scaffold(
      appBar: WorkListAppBar(
        title: 'Daftar Pekerja',
        subtitle: 'Role: ${_policy.actorRole.label}',
        isBusy: _isLoading || _isBusy,
        canAddWorker: canAddWorker,
        onRefresh: () => unawaited(_loadWorkers()),
        onScanQrAddWorker: () => unawaited(_handleScanQrAddWorker()),
        onOpenManagement: () =>
            AppNavigation.openUserManagement(context),
      ),
      body: WorkListBody(
        workers: _workers,
        isLoading: _isLoading,
        isBusy: _isBusy,
        canAddWorker: canAddWorker,
        errorMessage: _errorMessage,
        searchController: _searchController,
        onlyActive: _onlyActive,
        onOnlyActiveChanged: (val) => setState(() => _onlyActive = val),
        onRefresh: _loadWorkers,
        onScanQrAddWorker: () => unawaited(_handleScanQrAddWorker()),
        onWorkerTap: _openWorkerManagement,
      ),
    );
  }
}
