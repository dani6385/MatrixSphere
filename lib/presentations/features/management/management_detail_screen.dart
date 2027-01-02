import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/management_data.dart';
import 'widgets/management_appbar.dart';
import 'widgets/management_body.dart';
import 'widgets/management_form.dart' show ManagementWorkerScope;

/// Halaman detail & pembagian divisi untuk satu UID pekerja (Matrix / Seller).
class ManagementDetailScreen extends StatefulWidget {
  final String initialTargetUid;
  final String? initialShopId;
  final MatrixAppSource appSource;

  const ManagementDetailScreen({
    super.key,
    required this.initialTargetUid,
    this.initialShopId,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<ManagementDetailScreen> createState() => _ManagementDetailScreenState();
}

class _ManagementDetailScreenState extends State<ManagementDetailScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _uidController;
  late final TextEditingController _shopIdController;
  late final TextEditingController _matrixEmployeeIdController;
  late final TextEditingController _noteController;

  late final ManagementWorkerScope _activeScope;
  ManagedUserRecord _record = const ManagedUserRecord(uid: '');

  bool get _allowMatrixScope =>
      widget.appSource != MatrixAppSource.sellerSphere;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _actorMatrixActive = false;
  Set<int> _actorMatrixDivisions = const <int>{};
  Set<String> _actorOwnedShopIds = const <String>{};
  Map<String, Set<int>> _actorSellerDivisionsByShop =
      const <String, Set<int>>{};
  Set<String> _targetOwnedShopIds = const <String>{};
  Set<String> _initialSellerShopIds = const <String>{};

  static const Set<int> _operationalWorkDivisions = <int>{
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
  };

  bool get _canRecruitMatrix =>
      _allowMatrixScope &&
      _actorMatrixActive &&
      _actorMatrixDivisions.contains(DivisionAccess.owner);

  bool get _canRecruitSeller =>
      !_allowMatrixScope && _actorOwnedShopIds.isNotEmpty;

  bool get _canRecruitWorker =>
      _allowMatrixScope ? _canRecruitMatrix : _canRecruitSeller;

  Set<int> get _allowedMatrixDivisions {
    if (!_allowMatrixScope || !_actorMatrixActive) return const <int>{};
    final allowed = <int>{};
    if (_actorMatrixDivisions.contains(DivisionAccess.manager)) {
      allowed.addAll(_operationalWorkDivisions);
    }
    if (_actorMatrixDivisions.contains(DivisionAccess.superAdmin)) {
      allowed.add(DivisionAccess.basic);
      allowed.addAll(superAdminAssignableDivisions);
    }
    return allowed;
  }

  bool get _canAssignMatrixDivisions => _allowedMatrixDivisions.isNotEmpty;

  Set<int> get _lockedMatrixDivisions => const <int>{DivisionAccess.basic};

  String get _matrixDivisionHint {
    final allowed = _allowedMatrixDivisions;
    if (allowed.isEmpty) {
      return 'Divisi 1 aktif otomatis (Read-Only). Pembagian pekerjaan/divisi operasional (2–16) diatur oleh Manager (Divisi 18). Penunjukan 17/18/19 oleh Super Admin (Divisi 20).';
    }
    final sorted = allowed.toList()..sort();
    return 'Divisi yang boleh diatur: ${sorted.join(', ')} • Aktif otomatis: 1 (Read-Only)';
  }

  bool get _canSaveForm {
    if (_allowMatrixScope) {
      return _canRecruitMatrix || _canAssignMatrixDivisions;
    }
    if (_canRecruitSeller) return true;
    return _record.sellerShopIds.any(
      (shopId) => (_allowedSellerDivisionsForShop(shopId) ?? const <int>{})
          .isNotEmpty,
    );
  }

  bool get _canExportTelemetry =>
      _allowMatrixScope &&
      _actorMatrixActive &&
      (_actorMatrixDivisions.contains(DivisionAccess.auditor) ||
          _actorMatrixDivisions.contains(DivisionAccess.itTelemetryDelete));

  String get _actorLabel {
    if (_allowMatrixScope) {
      return _actorMatrixActive
          ? divisionRoleLabel(_actorMatrixDivisions)
          : 'Non-Matrix';
    }
    if (_actorOwnedShopIds.isNotEmpty) return 'Owner (D19)';
    final allSellerDivs = <int>{
      for (final divs in _actorSellerDivisionsByShop.values) ...divs,
    };
    return divisionRoleLabel(allSellerDivs);
  }

  @override
  void initState() {
    super.initState();
    _activeScope = _allowMatrixScope
        ? ManagementWorkerScope.matrix
        : ManagementWorkerScope.seller;

    final initialUid = widget.initialTargetUid.trim();
    final initialShop = (widget.initialShopId ?? '').trim();

    _uidController = TextEditingController(text: initialUid);
    _shopIdController = TextEditingController(text: initialShop);
    _matrixEmployeeIdController = TextEditingController();
    _noteController = TextEditingController();

    _record = ManagedUserRecord(
      uid: initialUid,
      sellerShopIds: initialShop.isEmpty
          ? const <String>[]
          : <String>[initialShop],
    );

    unawaited(_resolveCurrentActorPolicy());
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
      final divisions = parseDivisionIds(accessMap?['divisions']);
      final isSellerPortal = !_allowMatrixScope;

      final ownedShops = accessMap?['ownedShops'];
      final primaryShopId = (accessMap?['primaryShopId'] ?? '')
          .toString()
          .trim();
      final verifiedOwnedShops = <String>{};
      final candidateShops = <String>{
        if (primaryShopId.isNotEmpty) primaryShopId,
        if (ownedShops is Map)
          for (final entry in ownedShops.entries)
            if (entry.value == true && entry.key.toString().trim().isNotEmpty)
              entry.key.toString().trim(),
      };
      if (isSellerPortal) {
        for (final shopId in candidateShops) {
          final shopMap = await rtdbService
              .getMap('shopId/$shopId')
              .catchError((_) => null);
          final ownerId = (shopMap?['ownerId'] ?? shopMap?['ownerUid'] ?? '')
              .toString()
              .trim();
          final listedOwned =
              ownedShops is Map && ownedShops[shopId] == true;
          if (ownerId == currentUid || listedOwned) {
            verifiedOwnedShops.add(shopId);
          }
        }
      }

      final actorSellerDivsByShop = <String, Set<int>>{};
      final rawActorSellerDivs = accessMap?['sellerDivisions'];
      if (rawActorSellerDivs is Map) {
        for (final entry in rawActorSellerDivs.entries) {
          final shopKey = entry.key.toString().trim();
          if (shopKey.isEmpty) continue;
          actorSellerDivsByShop[shopKey] = parseDivisionIds(entry.value);
        }
      }

      if (!mounted) return;
      setState(() {
        _actorMatrixActive = isActive;
        _actorMatrixDivisions = divisions;
        _actorOwnedShopIds = verifiedOwnedShops;
        _actorSellerDivisionsByShop = actorSellerDivsByShop;
      });
    } catch (_) {}
  }

  Set<int>? _allowedSellerDivisionsForShop(String shopId) {
    if (_allowMatrixScope) return null;
    final actorDivs = _actorSellerDivisionsByShop[shopId] ?? const <int>{};
    if (actorDivs.contains(18)) {
      return _operationalWorkDivisions;
    }
    return const <int>{};
  }

  Set<int> _lockedSellerDivisionsForShop(String shopId) {
    final locked = <int>{1};
    if (!_allowMatrixScope && _targetOwnedShopIds.contains(shopId)) {
      locked.add(19);
    }
    return locked;
  }

  String? _sellerDivisionHintForShop(String shopId) {
    if (_allowMatrixScope) return null;
    final allowed = _allowedSellerDivisionsForShop(shopId) ?? const <int>{};
    if (allowed.isEmpty) {
      return _actorOwnedShopIds.contains(shopId)
          ? 'Owner (Divisi 19) berkuasa merekrut pekerja. Pembagian pekerjaan/divisi (1–16) diatur oleh Manager toko (Divisi 18).'
          : 'Hanya Manager toko (Divisi 18) yang dapat mengatur divisi pekerjaan (1–16).';
    }
    final locked = _lockedSellerDivisionsForShop(shopId);
    final sorted = allowed.toList()..sort();
    return 'Manager (Divisi 18) boleh mengatur divisi: ${sorted.join(', ')}'
        '${locked.isNotEmpty ? ' • Aktif otomatis: ${(locked.toList()..sort()).join(', ')}' : ''}';
  }

  void _syncControllers(ManagedUserRecord data) {
    _uidController.text = data.uid;
    _matrixEmployeeIdController.text = data.matrixEmployeeId ?? '';
    _noteController.text = data.note ?? '';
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
      final isSellerPortal = !_allowMatrixScope;
      Map<String, dynamic>? accessMap;
      bool deniedUidAccess = false;
      try {
        accessMap = await rtdbService.getMap('uid_access/$uid');
      } on FirebaseException catch (fe) {
        if (isSellerPortal && fe.code == 'permission-denied') {
          deniedUidAccess = true;
        } else {
          rethrow;
        }
      }

      final userMap = await rtdbService
          .getMap('users/$uid')
          .catchError((_) => null);

      final initialShop = (widget.initialShopId ?? '').trim();
      final shopsToInspect = <String>{
        if (initialShop.isNotEmpty) initialShop,
        ..._actorOwnedShopIds,
      };
      final targetOwnedShops = <String>{};
      final targetMemberShops = <String>{};
      if (isSellerPortal) {
        for (final shopId in shopsToInspect) {
          final shopMap = await rtdbService
              .getMap('shopId/$shopId')
              .catchError((_) => null);
          if (shopMap == null) continue;
          final ownerUid = (shopMap['ownerUid'] ?? shopMap['ownerId'] ?? '')
              .toString()
              .trim();
          if (ownerUid == uid) {
            targetOwnedShops.add(shopId);
            targetMemberShops.add(shopId);
          }
          final workersMap = shopMap['workers'];
          if (workersMap is Map && workersMap[uid] == true) {
            targetMemberShops.add(shopId);
          }
          final employeesMap = shopMap['employees'];
          if (employeesMap is Map) {
            for (final entry in employeesMap.entries) {
              final raw = entry.value;
              if (raw is Map &&
                  (raw['uid'] ?? entry.key).toString().trim() == uid) {
                targetMemberShops.add(shopId);
                break;
              }
            }
          }
        }

        if (deniedUidAccess && targetMemberShops.isEmpty) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage =
                'Akses ditolak: UID ini bukan pekerja atau pemilik di toko Anda.';
          });
          return;
        }
      }

      final empId = accessMap?['matrixEmployeeId']?.toString().trim();
      final empLookupKey = (empId != null && empId.isNotEmpty) ? empId : uid;
      final employeeMap = (!isSellerPortal && empLookupKey.isNotEmpty)
          ? await rtdbService
                .getMap('matrix/employees/$empLookupKey')
                .catchError((_) => null)
          : null;

      final loaded = ManagedUserRecord.fromRtdb(
        uid: uid,
        accessMap: accessMap,
        employeeMap: employeeMap,
        userMap: userMap,
      );

      final mergedShops = <String>{
        ...loaded.sellerShopIds,
        ...targetMemberShops,
        if (initialShop.isNotEmpty) initialShop,
      }.toList();

      final nextDivsByShop = <String, Set<int>>{
        for (final shopId in mergedShops)
          shopId: normalizeDivisionsWithBasic(
            loaded.sellerDivisionsByShop[shopId] ?? const <int>{},
          ),
      };
      for (final shopId in targetOwnedShops) {
        final current = Set<int>.from(nextDivsByShop[shopId] ?? const <int>{});
        current.add(19);
        nextDivsByShop[shopId] = normalizeDivisionsWithBasic(current);
      }

      final resolved = loaded.copyWith(
        matrixDivisions: normalizeDivisionsWithBasic(loaded.matrixDivisions),
        sellerShopIds: mergedShops,
        sellerDivisionsByShop: nextDivsByShop,
      );

      if (!mounted) return;
      setState(() {
        _record = resolved;
        _targetOwnedShopIds = targetOwnedShops;
        _initialSellerShopIds = Set<String>.from(mergedShops);
        _syncControllers(resolved);
        _isLoading = false;
        _errorMessage = deniedUidAccess
            ? 'Data uid_access pekerja belum dapat dibaca; Anda tetap dapat menetapkan divisi toko untuk UID ini.'
            : null;
      });
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordCrash(
              app: widget.appSource,
              error: e,
              stackTrace: st,
              reason: 'Gagal memuat data UID di ManagementDetailScreen',
              fatal: false,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat data UID: $e';
      });
    }
  }

  void _addShopId() {
    if (!_canRecruitSeller) return;
    final shopId = _shopIdController.text.trim();
    if (shopId.isEmpty) return;

    final nextShops = <String>{..._record.sellerShopIds, shopId}.toList();
    setState(() {
      _record = _record.copyWith(sellerShopIds: nextShops);
      _shopIdController.clear();
    });
  }

  void _removeShopId(String shopId) {
    if (!_canRecruitSeller) return;
    final nextShops = _record.sellerShopIds
        .where((id) => id != shopId)
        .toList();
    final nextDivsByShop = Map<String, Set<int>>.from(
      _record.sellerDivisionsByShop,
    )..remove(shopId);
    setState(() {
      _record = _record.copyWith(
        sellerShopIds: nextShops,
        sellerDivisionsByShop: nextDivsByShop,
      );
    });
  }

  void _toggleMatrixActive(bool value) {
    if (!_canRecruitMatrix) return;
    setState(() {
      _record = _record.copyWith(matrixActive: value);
    });
  }

  void _toggleMatrixDivision(int division) {
    if (!_allowedMatrixDivisions.contains(division)) return;
    if (_lockedMatrixDivisions.contains(division)) return;
    final next = Set<int>.from(_record.matrixDivisions);
    if (!next.add(division)) {
      next.remove(division);
    }
    setState(() {
      _record = _record.copyWith(
        matrixDivisions: normalizeDivisionsWithBasic(next),
      );
    });
  }

  void _toggleSellerDivision(String shopId, int division) {
    final allowed = _allowedSellerDivisionsForShop(shopId);
    if (allowed != null && !allowed.contains(division)) return;
    final locked = _lockedSellerDivisionsForShop(shopId);
    if (locked.contains(division)) return;

    final nextByShop = Map<String, Set<int>>.from(
      _record.sellerDivisionsByShop,
    );
    final current = Set<int>.from(nextByShop[shopId] ?? const <int>{});
    if (!current.add(division)) {
      current.remove(division);
    }
    if (!_allowMatrixScope && _targetOwnedShopIds.contains(shopId)) {
      current.add(19);
    }
    nextByShop[shopId] = normalizeDivisionsWithBasic(current);
    setState(() {
      _record = _record.copyWith(sellerDivisionsByShop: nextByShop);
    });
  }

  Future<void> _saveWorker({required String actionSummary}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final uid = _uidController.text.trim();
    final empIdRaw = _matrixEmployeeIdController.text.trim();
    final note = _noteController.text.trim();

    final nextShops = List<String>.from(_record.sellerShopIds);
    final removedShops = _initialSellerShopIds.difference(nextShops.toSet());

    final updated = _record.copyWith(
      uid: uid,
      matrixEmployeeId: empIdRaw.isEmpty ? null : empIdRaw,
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
      if (!_allowMatrixScope) {
        for (final shopId in nextShops) {
          if (_canRecruitSeller) {
            await rtdbService.setData(
              'uid_access/$uid/sellerShops/$shopId',
              true,
            );
            await rtdbService.setData('shopId/$shopId/workers/$uid', true);
          }
          final allowedForShop =
              _allowedSellerDivisionsForShop(shopId) ?? const <int>{};
          if (allowedForShop.isNotEmpty) {
            final divs = Set<int>.from(
              updated.sellerDivisionsByShop[shopId] ?? const <int>{},
            );
            if (_targetOwnedShopIds.contains(shopId)) {
              divs.add(19);
            }
            divs.remove(20);
            final normalizedDivs = normalizeDivisionsWithBasic(divs).toList()
              ..sort();
            await rtdbService.setData(
              'uid_access/$uid/sellerDivisions/$shopId',
              <String, bool>{for (final d in normalizedDivs) '$d': true},
            );
          }
        }
        if (_canRecruitSeller && removedShops.isNotEmpty) {
          for (final shopId in removedShops) {
            if (_targetOwnedShopIds.contains(shopId)) continue;
            await rtdbService.removeData('uid_access/$uid/sellerShops/$shopId');
            await rtdbService.removeData(
              'uid_access/$uid/sellerDivisions/$shopId',
            );
            await rtdbService.removeData('shopId/$shopId/workers/$uid');
          }
        }
      } else {
        final nowIso = DateTime.now().toIso8601String();
        final empKey = (empIdRaw.isNotEmpty &&
                !updated.looksLikeSellerEmployeeId)
            ? empIdRaw
            : uid;

        if (_canAssignMatrixDivisions) {
          final patch = updated.toUidAccessPatch(
            includeMatrixMeta: _canRecruitMatrix,
            includeMatrixDivisions: true,
            includeSellerMeta: false,
            includeSellerDivisions: false,
          );
          if (_canRecruitMatrix) {
            patch['uid'] = uid;
            patch['matrixEmployeeId'] = empKey;
          }
          await rtdbService.updateData('uid_access/$uid', patch);
        } else if (_canRecruitMatrix) {
          // Owner (Divisi 19): rekrut/aktifkan pekerja dengan Divisi 1 dasar
          // tanpa menimpa divisi operasional yang sudah diberikan Divisi 18.
          await rtdbService.updateData('uid_access/$uid', <String, Object?>{
            'uid': uid,
            'matrixEmployeeId': empKey,
            'matrixActive': updated.matrixActive,
            'divisions/1': true,
            if (note.isNotEmpty) 'approvalNote': note,
            'updatedAt': nowIso,
          });
        }

        if (_canRecruitMatrix || _canAssignMatrixDivisions) {
          await rtdbService.updateData(
            'matrix/employees/$empKey',
            <String, Object?>{
              'uid': uid,
              'employeeId': empKey,
              if (updated.displayName.trim().isNotEmpty) ...{
                'displayName': updated.displayName.trim(),
                'name': updated.displayName.trim(),
              },
              if (updated.email.trim().isNotEmpty)
                'email': updated.email.trim(),
              'active': updated.matrixActive,
              'updatedAt': nowIso,
            },
          );
        }
      }

      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _initialSellerShopIds = Set<String>.from(nextShops);
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'worker_policy_saved',
              params: <String, Object?>{
                'target_uid': uid,
                'scope': _activeScope.name,
                'shops_count': nextShops.length,
                'actor_label': _actorLabel,
              },
            )
            .catchError((_) {}),
      );

      showCenterSnackBar(
        context,
        '$actionSummary berhasil disimpan.',
        isSuccess: true,
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordCrash(
              app: widget.appSource,
              error: e,
              stackTrace: st,
              reason: 'Gagal menyimpan $actionSummary untuk UID $uid',
              fatal: false,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal menyimpan perubahan: $e';
      });
      showCenterSnackBar(context, 'Gagal menyimpan perubahan: $e', isError: true);
    }
  }

  Future<void> _exportTelemetry() async {
    try {
      final logs = await _unifiedService
          .watchLogs(filterApp: widget.appSource, limit: 30)
          .first;
      final payload = <String, dynamic>{
        'screen': 'management_detail_screen',
        'appKey': widget.appSource.key,
        'targetUid': _record.uid,
        'actorLabel': _actorLabel,
        'logs': logs.map((e) => e.toMap()).toList(),
      };
      final savedPath = await downloadTelemetryFile(
        fileName: 'management_telemetry.json',
        content: const JsonEncoder.withIndent('  ').convert(payload),
      );
      if (!mounted) return;
      showCenterSnackBar(context, 'Telemetri disimpan: $savedPath');
    } catch (_) {}
  }

  void _openMonitor() {
    final uid = _uidController.text.trim();
    unawaited(
      AppNavigation.pushToMonitor<void>(
        context,
        targetUid: uid.isEmpty ? null : uid,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isLoading || _isSaving;

    return Scaffold(
      appBar: ManagementAppBar(
        title: _allowMatrixScope
            ? 'Kelola Pekerja Matrix'
            : 'Kelola Pekerja Toko',
        subtitle: _actorLabel,
        isBusy: isBusy,
        canExportTelemetry: _canExportTelemetry,
        onRefresh: () => unawaited(_loadRecord()),
        onExportTelemetry: () => unawaited(_exportTelemetry()),
        onOpenMonitor: _openMonitor,
      ),
      body: ManagementBody(
        record: _record,
        actorLabel: _actorLabel,
        activeScope: _activeScope,
        allowMatrixScope: _allowMatrixScope,
        isLoading: _isLoading,
        isBusy: _isSaving,
        canRecruitWorker: _canRecruitWorker,
        canAssignMatrixDivisions: _canAssignMatrixDivisions,
        allowedMatrixDivisions: _allowedMatrixDivisions,
        lockedMatrixDivisions: _lockedMatrixDivisions,
        matrixDivisionHint: _matrixDivisionHint,
        canSave: _canSaveForm,
        errorMessage: _errorMessage,
        formKey: _formKey,
        uidController: _uidController,
        shopIdController: _shopIdController,
        matrixEmployeeIdController: _matrixEmployeeIdController,
        noteController: _noteController,
        onRefresh: _loadRecord,
        onMatrixActiveChanged: _toggleMatrixActive,
        onAddShopId: _addShopId,
        onRemoveShopId: _removeShopId,
        onToggleMatrixDivision: _toggleMatrixDivision,
        onToggleSellerDivision: _toggleSellerDivision,
        allowedSellerDivisionsForShop: _allowedSellerDivisionsForShop,
        lockedSellerDivisionsForShop: _lockedSellerDivisionsForShop,
        sellerDivisionHintForShop: _sellerDivisionHintForShop,
        onSave: () => unawaited(
          _saveWorker(
            actionSummary: _allowMatrixScope
                ? 'Simpan kebijakan pekerja Matrix'
                : 'Simpan kebijakan pekerja Seller',
          ),
        ),
      ),
    );
  }
}
