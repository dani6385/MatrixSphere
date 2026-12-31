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
  bool _actorMatrixActive = false;
  Set<int> _actorMatrixDivisions = const <int>{};
  Set<String> _actorOwnedShopIds = const <String>{};
  Map<String, Set<int>> _actorSellerDivisionsByShop =
      const <String, Set<int>>{};
  Set<String> _targetOwnedShopIds = const <String>{};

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

  /// Owner (Divisi 19) berkuasa merekrut/menerima/mencabut pekerja.
  bool get _canRecruitMatrix =>
      _allowMatrixScope &&
      _actorMatrixActive &&
      _actorMatrixDivisions.contains(DivisionAccess.owner);

  bool get _canRecruitSeller =>
      !_allowMatrixScope && _actorOwnedShopIds.isNotEmpty;

  bool get _canRecruitWorker =>
      _allowMatrixScope ? _canRecruitMatrix : _canRecruitSeller;

  /// Manager (Divisi 18) memberi pekerjaan / mengatur divisi operasional (1–16).
  /// Super Admin (Divisi 20) hanya menunjuk Owner (19), Manager (18), Auditor (17).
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
      return 'Pembagian pekerjaan/divisi operasional (1–16) diatur oleh Manager (Divisi 18). Penunjukan 17/18/19 oleh Super Admin (Divisi 20).';
    }
    final sorted = allowed.toList()..sort();
    return 'Divisi yang boleh diatur: ${sorted.join(', ')}'
        '${_lockedMatrixDivisions.isNotEmpty ? ' • Terkunci: ${_lockedMatrixDivisions.join(', ')}' : ''}';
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

  @override
  void initState() {
    super.initState();
    _policy = ManagementRolePolicy.fromRole(
      widget.actorRole ?? MatrixManagementRole.viewer,
    );

    final initialUid = (widget.initialTargetUid ?? '').trim();
    final initialShop = (widget.initialShopId ?? '').trim();
    _activeScope = _allowMatrixScope
        ? ManagementWorkerScope.matrix
        : ManagementWorkerScope.seller;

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
      final isSellerOwner = verifiedOwnedShops.isNotEmpty;
      final isSellerManagerOrHr = actorSellerDivsByShop.values.any(
        (divs) => divs.contains(18) || divs.contains(13),
      );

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
      } else if (isSellerPortal && (isSellerOwner || isSellerManagerOrHr)) {
        // Owner toko / Manager Seller boleh kelola pekerja & divisi Seller
        // sesuai batas divisi yang diperbolehkan, bukan akses Matrix.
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
        _actorMatrixActive = isActive;
        _actorMatrixDivisions = divisions;
        _actorOwnedShopIds = verifiedOwnedShops;
        _actorSellerDivisionsByShop = actorSellerDivsByShop;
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

  Set<int>? _allowedSellerDivisionsForShop(String shopId) {
    if (_allowMatrixScope) return null;
    final actorDivs = _actorSellerDivisionsByShop[shopId] ?? const <int>{};
    // Manager toko (Divisi 18) yang berwenang memberi pekerjaan/divisi (1–16).
    if (actorDivs.contains(18)) {
      return _operationalWorkDivisions;
    }
    return const <int>{};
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
        '${locked.isNotEmpty ? ' • Terkunci: ${(locked.toList()..sort()).join(', ')}' : ''}';
  }

  Set<int> _lockedSellerDivisionsForShop(String shopId) {
    final locked = <int>{1};
    if (!_allowMatrixScope && _targetOwnedShopIds.contains(shopId)) {
      locked.add(19);
    }
    return locked;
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
      final employeeMap =
          (!isSellerPortal && empId != null && empId.isNotEmpty)
          ? await rtdbService
                .getMap('matrix/employees/$empId')
                .catchError((_) => null)
          : null;

      final loaded = ManagedUserRecord.fromRtdb(
        uid: uid,
        accessMap: accessMap,
        employeeMap: employeeMap,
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
      final suggestedScope = isSellerPortal
          ? ManagementWorkerScope.seller
          : ManagementWorkerScope.matrix;

      if (!mounted) return;
      setState(() {
        _record = resolved;
        _targetOwnedShopIds = targetOwnedShops;
        _activeScope = suggestedScope;
        _syncControllers(resolved);
        _isLoading = false;
        _errorMessage = deniedUidAccess
            ? 'Data uid_access pekerja belum dapat dibaca; Anda tetap dapat menetapkan divisi toko untuk UID ini.'
            : null;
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
    final allowed = _allowedSellerDivisionsForShop(shopId);
    if (allowed != null && !allowed.contains(division)) return;
    final locked = _lockedSellerDivisionsForShop(shopId);
    if (locked.contains(division)) return;

    final nextByShop =
        Map<String, Set<int>>.from(_record.sellerDivisionsByShop);
    final current = Set<int>.from(nextByShop[shopId] ?? const <int>{});
    if (!current.add(division)) {
      final hasHigher = current.any((d) => d >= 2 && d <= 20);
      if (division == 1 && hasHigher) return;
      current.remove(division);
    }
    if (!_allowMatrixScope && _targetOwnedShopIds.contains(shopId)) {
      current.add(19);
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

      if (isSellerPortal) {
        // Owner shopId (Divisi 19) merekrut/mencabut pekerja; Manager shopId (Divisi 18)
        // mengatur divisi pekerjaan (1–16) di `sellerDivisions/$shopId`.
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
            if (divs.isNotEmpty) {
              final normalizedDivs = normalizeDivisionsWithBasic(divs).toList()
                ..sort();
              await rtdbService.setData(
                'uid_access/$uid/sellerDivisions/$shopId',
                <String, bool>{for (final d in normalizedDivs) '$d': true},
              );
            }
          }
        }
        if (clearShopsOnRevoke && _canRecruitSeller) {
          for (final shopId in _record.sellerShopIds) {
            if (_targetOwnedShopIds.contains(shopId)) continue;
            await rtdbService.removeData('uid_access/$uid/sellerShops/$shopId');
            await rtdbService.removeData(
              'uid_access/$uid/sellerDivisions/$shopId',
            );
            await rtdbService.removeData('shopId/$shopId/workers/$uid');
          }
        }
      } else {
        await rtdbService.updateData(
          'uid_access/$uid',
          updated.toUidAccessPatch(
            includeMatrixMeta: isMatrixSave && _canRecruitMatrix,
            includeMatrixDivisions:
                isMatrixSave && (_canRecruitMatrix || _canAssignMatrixDivisions),
            includeSellerMeta: false,
            includeSellerDivisions: false,
          ),
        );
      }

      if (isMatrixSave &&
          _canRecruitMatrix &&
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
        allowedSellerDivisionsForShop: _allowedSellerDivisionsForShop,
        lockedSellerDivisionsForShop: _lockedSellerDivisionsForShop,
        sellerDivisionHintForShop: _sellerDivisionHintForShop,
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
