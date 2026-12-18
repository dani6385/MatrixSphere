import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/management_appbar.dart';
import 'widgets/management_body.dart';
import 'widgets/management_data.dart';
import 'widgets/management_roles.dart';

class ManagementScreen extends StatefulWidget {
  final String? initialTargetUid;
  final String? initialShopId;
  final MatrixManagementRole actorRole;
  final MatrixAppSource appSource;

  const ManagementScreen({
    super.key,
    this.initialTargetUid,
    this.initialShopId,
    this.actorRole = MatrixManagementRole.admin,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _uidController;
  late final TextEditingController _shopIdController;
  late final TextEditingController _matrixEmployeeIdController;
  late final TextEditingController _noteController;

  late ManagementRolePolicy _policy;
  ManagedUserRecord _record = const ManagedUserRecord(uid: '');

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _policy = ManagementRolePolicy.fromRole(widget.actorRole);

    final initialUid = (widget.initialTargetUid ?? '').trim();
    final initialShop = (widget.initialShopId ?? '').trim();

    _uidController = TextEditingController(text: initialUid);
    _shopIdController = TextEditingController(text: initialShop);
    _matrixEmployeeIdController = TextEditingController();
    _noteController = TextEditingController();

    _record = ManagedUserRecord(
      uid: initialUid,
      sellerShopIds: initialShop.isEmpty ? const <String>[] : <String>[initialShop],
    );

    _unifiedService.setCurrentRoute('/user-management');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'management_screen',
            screenClass: 'ManagementScreen',
          )
          .then(
            (_) => _unifiedService.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message:
                  'Membuka ManagementScreen (actorRole: ${_policy.actorRole.key}, targetUid: ${initialUid.isEmpty ? '-' : initialUid})',
            ),
          )
          .catchError((_) {}),
    );

    if (initialUid.isNotEmpty) {
      unawaited(_loadRecord(initialUid));
    }
  }

  @override
  void dispose() {
    _uidController.dispose();
    _shopIdController.dispose();
    _matrixEmployeeIdController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _syncControllers(ManagedUserRecord data) {
    _uidController.text = data.uid;
    _matrixEmployeeIdController.text = data.matrixEmployeeId ?? '';
    _noteController.text = data.note ?? '';
  }

  void _recordError(
    Object error,
    StackTrace stackTrace,
    String reason, {
    String eventName = 'management_error',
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
                'screen': 'management_screen',
                'target_uid': _record.uid,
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
                'target_uid': _record.uid,
                'actor_role': _policy.actorRole.key,
                'error': error.toString(),
              },
            ),
          )
          .catchError((_) {}),
    );
  }

  Future<void> _loadRecord([String? overrideUid]) async {
    final uid = (overrideUid ?? _uidController.text).trim();
    if (uid.isEmpty) {
      setState(() => _errorMessage = 'Masukkan UID target terlebih dahulu.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final accessMap = await rtdbService.getMap('uid_access/$uid');
      final empId = accessMap?['matrixEmployeeId']?.toString().trim();
      final employeeMap = (empId != null && empId.isNotEmpty)
          ? await rtdbService.getMap('matrix/employees/$empId')
          : null;

      final loaded = ManagedUserRecord.fromRtdb(
        uid: uid,
        accessMap: accessMap,
        employeeMap: employeeMap,
      );

      final initialShop = (widget.initialShopId ?? '').trim();
      final mergedShops = <String>{
        ...loaded.sellerShopIds,
        if (initialShop.isNotEmpty) initialShop,
      }.toList();

      final resolved = loaded.copyWith(sellerShopIds: mergedShops);

      if (!mounted) return;
      setState(() {
        _record = resolved;
        _syncControllers(resolved);
        _isLoading = false;
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'management_uid_loaded',
              params: <String, Object?>{
                'target_uid': uid,
                'seller_status': resolved.sellerStatus.key,
                'is_matrix_member': resolved.isMatrixMember,
              },
            )
            .catchError((_) {}),
      );
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal memuat data UID di ManagementScreen',
        eventName: 'management_uid_load_failed',
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat data UID: $e';
      });
    }
  }

  void _addShopId() {
    final shopId = _shopIdController.text.trim();
    if (shopId.isEmpty) return;

    final nextShops = <String>{..._record.sellerShopIds, shopId}.toList();
    setState(() {
      _record = _record.copyWith(sellerShopIds: nextShops);
      _shopIdController.clear();
    });
  }

  void _removeShopId(String shopId) {
    final nextShops =
        _record.sellerShopIds.where((id) => id != shopId).toList();
    setState(() {
      _record = _record.copyWith(sellerShopIds: nextShops);
    });
  }

  Future<void> _applyDecision({
    required SellerApprovalStatus status,
    required String actionSummary,
    bool clearShopsOnRevoke = false,
  }) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final uid = _uidController.text.trim();
    final empIdRaw = _matrixEmployeeIdController.text.trim();
    final note = _noteController.text.trim();

    final nextShops = clearShopsOnRevoke
        ? const <String>[]
        : List<String>.from(_record.sellerShopIds);

    final updated = _record.copyWith(
      uid: uid,
      matrixEmployeeId: empIdRaw.isEmpty ? null : empIdRaw,
      sellerStatus: status,
      sellerShopIds: nextShops,
      note: note.isEmpty ? null : note,
      updatedAt: DateTime.now().toIso8601String(),
    );

    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _record = updated;
    });

    try {
      await rtdbService.updateData('uid_access/$uid', updated.toUidAccessPatch());

      await rtdbService.updateData('seller_approvals/$uid', <String, Object?>{
        'uid': uid,
        'status': status.key,
        'shops': <String, bool>{for (final s in nextShops) s: true},
        'note': note,
        'actorRole': _policy.actorRole.key,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      if (_policy.canEditMatrixMembership &&
          empIdRaw.isNotEmpty &&
          !updated.looksLikeSellerEmployeeId) {
        await rtdbService.updateData('matrix/employees/$empIdRaw', <String, Object?>{
          'role': updated.matrixRole.key,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'seller_approval_${status.key}',
              params: <String, Object?>{
                'target_uid': uid,
                'seller_status': status.key,
                'shops_count': nextShops.length,
                'actor_role': _policy.actorRole.key,
              },
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'uid_access',
                targetId: uid,
                summary: actionSummary,
                changes: <String, dynamic>{
                  'sellerStatus': status.key,
                  'matrixRole': updated.matrixRole.key,
                  'sellerShops': nextShops,
                },
              ),
            )
            .then(
              (_) => _unifiedService.recordLog(
                app: widget.appSource,
                level: TelemetryLogLevel.info,
                message: '$actionSummary untuk UID $uid (${status.key})',
              ),
            )
            .catchError((_) {}),
      );

      _showSnackBar('$actionSummary berhasil disimpan.');
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal menyimpan $actionSummary untuk UID $uid',
        eventName: 'management_save_failed',
      );
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal menyimpan perubahan: $e';
      });
      _showSnackBar('Gagal menyimpan perubahan: $e', isError: true);
    }
  }

  Future<void> _exportTelemetry() async {
    try {
      final logs = await _unifiedService
          .watchLogs(filterApp: widget.appSource, limit: 30)
          .first;
      final payload = <String, dynamic>{
        'screen': 'management_screen',
        'appKey': widget.appSource.key,
        'targetUid': _record.uid,
        'actorRole': _policy.actorRole.key,
        'logs': logs.map((e) => e.toMap()).toList(),
      };
      final savedPath = await downloadTelemetryFile(
        fileName: 'management_telemetry.json',
        content: const JsonEncoder.withIndent('  ').convert(payload),
      );

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'management_telemetry_exported',
              params: <String, Object?>{'target_uid': _record.uid},
            )
            .catchError((_) {}),
      );

      _showSnackBar('Telemetri disimpan: $savedPath');
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal ekspor telemetri ManagementScreen',
        eventName: 'management_telemetry_export_failed',
      );
    }
  }

  void _openMonitor() {
    final uid = _uidController.text.trim();
    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: 'management_open_monitor',
            params: <String, Object?>{'target_uid': uid},
          )
          .catchError((_) {}),
    );
    unawaited(
      AppNavigation.pushToMonitor<void>(
        context,
        targetUid: uid.isEmpty ? null : uid,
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
    final isBusy = _isLoading || _isSaving;

    return Scaffold(
      appBar: ManagementAppBar(
        title: 'Approval & Akses UID',
        subtitle: 'Role: ${_policy.actorRole.label}',
        isBusy: isBusy,
        canExportTelemetry: _policy.canExportTelemetry,
        onRefresh: () => unawaited(_loadRecord()),
        onExportTelemetry: () => unawaited(_exportTelemetry()),
        onOpenMonitor: _openMonitor,
      ),
      body: ManagementBody(
        record: _record,
        policy: _policy,
        isLoading: _isLoading,
        isBusy: _isSaving,
        errorMessage: _errorMessage,
        formKey: _formKey,
        uidController: _uidController,
        shopIdController: _shopIdController,
        matrixEmployeeIdController: _matrixEmployeeIdController,
        noteController: _noteController,
        onRefresh: _loadRecord,
        onRoleChanged: (role) => setState(() {
          _record = _record.copyWith(matrixRole: role);
        }),
        onStatusChanged: (status) => setState(() {
          _record = _record.copyWith(sellerStatus: status);
        }),
        onAddShopId: _addShopId,
        onRemoveShopId: _removeShopId,
        onApproveSeller: () => unawaited(
          _applyDecision(
            status: SellerApprovalStatus.approved,
            actionSummary: 'Approve akses seller',
          ),
        ),
        onRejectSeller: () => unawaited(
          _applyDecision(
            status: SellerApprovalStatus.rejected,
            actionSummary: 'Reject akses seller',
          ),
        ),
        onRevokeSeller: () => unawaited(
          _applyDecision(
            status: SellerApprovalStatus.revoked,
            actionSummary: 'Revoke akses seller',
            clearShopsOnRevoke: true,
          ),
        ),
        onSave: () => unawaited(
          _applyDecision(
            status: _record.sellerStatus,
            actionSummary: 'Simpan kebijakan UID',
          ),
        ),
      ),
    );
  }
}
