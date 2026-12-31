import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/management_appbar.dart';
import 'widgets/management_body.dart';
import 'widgets/management_form.dart' show ManagementWorkerScope;
import 'data/management_data.dart';
import 'widgets/management_roles.dart';

class ManagementScreen extends StatefulWidget {
  final String? initialTargetUid;
  final String? initialShopId;
  final MatrixManagementRole? actorRole;
  final MatrixAppSource appSource;

  const ManagementScreen({
    super.key,
    this.initialTargetUid,
    this.initialShopId,
    this.actorRole,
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
  late ManagementWorkerScope _activeScope;
  ManagedUserRecord _record = const ManagedUserRecord(uid: '');

  bool get _allowMatrixScope =>
      widget.appSource != MatrixAppSource.sellerSphere;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _policy = ManagementRolePolicy.fromRole(
      widget.actorRole ?? MatrixManagementRole.viewer,
    );

    final initialUid = (widget.initialTargetUid ?? '').trim();
    final initialShop = (widget.initialShopId ?? '').trim();
    _activeScope = (!_allowMatrixScope || initialShop.isNotEmpty)
        ? ManagementWorkerScope.seller
        : ManagementWorkerScope.matrix;

    _uidController = TextEditingController(text: initialUid);
    _shopIdController = TextEditingController(text: initialShop);
    _matrixEmployeeIdController = TextEditingController();
    _noteController = TextEditingController();

    _record = ManagedUserRecord(
      uid: initialUid,
      sellerShopIds: initialShop.isEmpty ? const <String>[] : <String>[initialShop],
    );

    _unifiedService.setCurrentRoute('/user-management');
    if (widget.actorRole == null) {
      unawaited(_resolveCurrentActorPolicy());
    }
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

  Future<void> _resolveCurrentActorPolicy() async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (currentUid.isEmpty) return;

    try {
      final accessMap = await rtdbService.getMap('uid_access/$currentUid');
      final isActive = accessMap?['matrixActive'] == true;
      final rawRole = (accessMap?['matrixRole'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final divisions = parseDivisionIds(accessMap?['divisions']);
      final hasMinDivs = divisions.length >= minRequiredDivisionsPerUid;

      MatrixManagementRole resolvedRole = MatrixManagementRole.viewer;
      final isSellerPortal = widget.appSource == MatrixAppSource.sellerSphere;
      final ownedShops = accessMap?['ownedShops'];
      final primaryShopId = (accessMap?['primaryShopId'] ?? '')
          .toString()
          .trim();
      final isSellerOwner =
          (ownedShops is Map && ownedShops.values.any((v) => v == true)) ||
          (primaryShopId.isNotEmpty &&
              (await rtdbService
                      .getMap('shopId/$primaryShopId')
                      .catchError((_) => null))?['ownerId'] ==
                  currentUid);

      if (!isSellerPortal &&
          isActive &&
          (rawRole == 'super_admin' ||
              (hasMinDivs && divisions.contains(DivisionAccess.superAdmin)))) {
        resolvedRole = MatrixManagementRole.superAdmin;
      } else if (!isSellerPortal &&
          isActive &&
          (rawRole == 'matrix_admin' ||
              rawRole == 'admin' ||
              (hasMinDivs &&
                  divisions.contains(DivisionAccess.userManagement)))) {
        resolvedRole = MatrixManagementRole.admin;
      } else if (isSellerPortal && isSellerOwner) {
        // Owner toko Seller boleh approve/kelola pekerja & divisi Seller tokonya,
        // tetapi TIDAK boleh mengubah keanggotaan/divisi Matrix.
        resolvedRole = MatrixManagementRole.admin;
      } else if (isActive &&
          hasMinDivs &&
          divisions.contains(DivisionAccess.approval)) {
        resolvedRole = MatrixManagementRole.operationsAdmin;
      } else if (isActive && rawRole.isNotEmpty) {
        resolvedRole = MatrixManagementRole.fromRaw(rawRole);
      }

      if (!mounted) return;
      setState(() {
        _policy = ManagementRolePolicy.fromRole(resolvedRole);
      });
    } catch (_) {
      // Fail-closed: biarkan kebijakan viewer bila gagal membaca uid_access.
    }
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
      final employeeMap =
          (widget.appSource != MatrixAppSource.sellerSphere &&
              empId != null &&
              empId.isNotEmpty)
          ? await rtdbService
                .getMap('matrix/employees/$empId')
                .catchError((_) => null)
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
      final suggestedScope = !_allowMatrixScope
          ? ManagementWorkerScope.seller
          : (initialShop.isNotEmpty ||
                (!resolved.isMatrixMember && resolved.sellerShopIds.isNotEmpty))
          ? ManagementWorkerScope.seller
          : ManagementWorkerScope.matrix;

      if (!mounted) return;
      setState(() {
        _record = resolved;
        _activeScope = suggestedScope;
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
    final nextDivsByShop =
        Map<String, Set<int>>.from(_record.sellerDivisionsByShop)
          ..remove(shopId);
    setState(() {
      _record = _record.copyWith(
        sellerShopIds: nextShops,
        sellerDivisionsByShop: nextDivsByShop,
      );
    });
  }

  void _toggleMatrixActive(bool value) {
    if (!_policy.canEditMatrixMembership) return;
    setState(() {
      _record = _record.copyWith(matrixActive: value);
    });
  }

  void _toggleMatrixDivision(int division) {
    if (!_policy.canEditMatrixMembership) return;
    final next = Set<int>.from(_record.matrixDivisions);
    if (!next.add(division)) {
      // Divisi 1 tidak dapat dihapus selama masih ada divisi 2–20 aktif.
      final hasHigher = next.any((d) => d >= 2 && d <= 20);
      if (division == 1 && hasHigher) return;
      next.remove(division);
    }
    setState(() {
      _record = _record.copyWith(
        matrixDivisions: normalizeDivisionsWithBasic(next),
      );
    });
  }

  void _toggleSellerDivision(String shopId, int division) {
    if (!_policy.canApproveSeller) return;
    final nextByShop =
        Map<String, Set<int>>.from(_record.sellerDivisionsByShop);
    final current = Set<int>.from(nextByShop[shopId] ?? const <int>{});
    if (!current.add(division)) {
      final hasHigher = current.any((d) => d >= 2 && d <= 20);
      if (division == 1 && hasHigher) return;
      current.remove(division);
    }
    final normalized = normalizeDivisionsWithBasic(current);
    if (normalized.isEmpty) {
      nextByShop.remove(shopId);
    } else {
      nextByShop[shopId] = normalized;
    }
    setState(() {
      _record = _record.copyWith(sellerDivisionsByShop: nextByShop);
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
      final isSellerPortal = !_allowMatrixScope;
      final effectiveScope = isSellerPortal
          ? ManagementWorkerScope.seller
          : _activeScope;
      final isMatrixSave = effectiveScope == ManagementWorkerScope.matrix;
      final isSellerSave = effectiveScope == ManagementWorkerScope.seller;

      if (isSellerPortal) {
        // Owner toko Seller hanya boleh menulis child path `sellerShops/$shopId`
        // dan `sellerDivisions/$shopId` miliknya sendiri (bukan node Matrix).
        for (final shopId in nextShops) {
          await rtdbService.setData('uid_access/$uid/sellerShops/$shopId', true);
          final divs = updated.sellerDivisionsByShop[shopId] ?? const <int>{};
          if (divs.isNotEmpty) {
            final normalizedDivs = normalizeDivisionsWithBasic(divs).toList()
              ..sort();
            await rtdbService.setData(
              'uid_access/$uid/sellerDivisions/$shopId',
              <String, bool>{for (final d in normalizedDivs) '$d': true},
            );
          }
        }
        if (clearShopsOnRevoke) {
          for (final shopId in _record.sellerShopIds) {
            await rtdbService.removeData('uid_access/$uid/sellerShops/$shopId');
            await rtdbService.removeData(
              'uid_access/$uid/sellerDivisions/$shopId',
            );
          }
        }
      } else {
        await rtdbService.updateData(
          'uid_access/$uid',
          updated.toUidAccessPatch(
            includeMatrixMeta: isMatrixSave && _policy.canEditMatrixMembership,
            includeMatrixDivisions:
                isMatrixSave && _policy.canEditMatrixMembership,
            includeSellerMeta: isSellerSave && _policy.canApproveSeller,
            includeSellerDivisions: isSellerSave && _policy.canApproveSeller,
          ),
        );

        if (isSellerSave) {
          final actorUid = FirebaseAuth.instance.currentUser?.uid ?? '';
          final nowIso = DateTime.now().toIso8601String();
          await rtdbService.updateData('approvals/users/$uid', <String, Object?>{
            'uid': uid,
            'status': status.key,
            'shops': <String, bool>{for (final s in nextShops) s: true},
            'note': note,
            'actorRole': _policy.actorRole.key,
            if (actorUid.isNotEmpty) 'approvedByUid': actorUid,
            'approvedAt': nowIso,
            'updatedAt': nowIso,
          });
        }
      }

      if (isMatrixSave &&
          _policy.canEditMatrixMembership &&
          empIdRaw.isNotEmpty &&
          !updated.looksLikeSellerEmployeeId) {
        await rtdbService.updateData('matrix/employees/$empIdRaw', <String, Object?>{
          'role': updated.matrixRole.key,
          'active': updated.matrixActive,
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
                  'matrixActive': updated.matrixActive,
                  'sellerShops': nextShops,
                  'matrixDivisions': updated.matrixDivisions.toList()..sort(),
                  'sellerDivisions': <String, List<int>>{
                    for (final entry in updated.sellerDivisionsByShop.entries)
                      entry.key: (entry.value.toList()..sort()),
                  },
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
    showCenterSnackBar(context, message, isError: isError);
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
        activeScope: _activeScope,
        allowMatrixScope: _allowMatrixScope,
        onScopeChanged: (scope) => setState(() => _activeScope = scope),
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
        onMatrixActiveChanged: _toggleMatrixActive,
        onStatusChanged: (status) => setState(() {
          _record = _record.copyWith(sellerStatus: status);
        }),
        onAddShopId: _addShopId,
        onRemoveShopId: _removeShopId,
        onToggleMatrixDivision: _toggleMatrixDivision,
        onToggleSellerDivision: _toggleSellerDivision,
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
            actionSummary: _activeScope == ManagementWorkerScope.matrix
                ? 'Simpan kebijakan pekerja Matrix'
                : 'Simpan kebijakan pekerja Seller',
          ),
        ),
      ),
    );
  }
}
