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

/// Halaman modular **Daftar Pekerja** (mode **List** / **Grid** + `photoUrl`).
/// - Tanpa `initialTargetUid`: menampilkan daftar seluruh pekerja (Matrix atau Seller `shopId`).
/// - Dengan `initialTargetUid` (atau saat mengetuk kartu pekerja): membuka detail & pembagian divisi.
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

  String? _pickNonEmpty(List<Object?> candidates) {
    for (final item in candidates) {
      final value = item?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  Future<void> _loadWorkers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final isSellerPortal = !_allowMatrixScope;
      final currentUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
      final byKey = <String, WorkerDirectoryItem>{};
      bool canRecruit = false;

      final userCache = <String, Map<String, dynamic>?>{};
      final accessCache = <String, Map<String, dynamic>?>{};

      Future<Map<String, dynamic>?> getUserSafe(String uid) async {
        if (uid.isEmpty) return null;
        if (userCache.containsKey(uid)) return userCache[uid];
        final data = await rtdbService
            .getMap('users/$uid')
            .catchError((_) => null);
        userCache[uid] = data;
        return data;
      }

      Future<Map<String, dynamic>?> getAccessSafe(String uid) async {
        if (uid.isEmpty) return null;
        if (accessCache.containsKey(uid)) return accessCache[uid];
        final data = await rtdbService
            .getMap('uid_access/$uid')
            .catchError((_) => null);
        accessCache[uid] = data;
        return data;
      }

      Map<String, dynamic>? actorAccess;
      if (currentUid.isNotEmpty) {
        actorAccess = await getAccessSafe(currentUid);
      }

      if (!isSellerPortal) {
        // Matrix Sphere: hanya baca `matrix/employees` + `users/$uid` + `uid_access/$uid`.
        final actorDivs = parseDivisionIds(actorAccess?['divisions']);
        canRecruit =
            actorAccess?['matrixActive'] == true && actorDivs.contains(19);

        final matrixEmployees = await rtdbService.getMap('matrix/employees');
        if (matrixEmployees != null) {
          for (final entry in matrixEmployees.entries) {
            final raw = entry.value;
            if (raw is! Map) continue;
            final map = Map<String, dynamic>.from(raw);
            final empId = entry.key.toString().trim();
            final uid = _pickNonEmpty([map['uid'], empId]) ?? '';
            if (uid.isEmpty) continue;

            final userMap = await getUserSafe(uid);
            final accessMap = await getAccessSafe(uid);
            final divisions = normalizeDivisionsWithBasic(
              parseDivisionIds(accessMap?['divisions']),
            );

            byKey['matrix:$uid'] = WorkerDirectoryItem(
              uid: uid,
              employeeId: empId,
              name:
                  _pickNonEmpty([
                    userMap?['displayName'],
                    userMap?['name'],
                    map['name'],
                    map['displayName'],
                    accessMap?['displayName'],
                  ]) ??
                  '',
              email:
                  _pickNonEmpty([
                    userMap?['email'],
                    map['email'],
                    accessMap?['email'],
                  ]) ??
                  '',
              photoUrl: _pickNonEmpty([
                userMap?['photoUrl'],
                userMap?['photo_url'],
                userMap?['avatarUrl'],
                map['photoUrl'],
                map['photo_url'],
              ]),
              bannerUrl: _pickNonEmpty([
                userMap?['bannerUrl'],
                userMap?['banner_url'],
                userMap?['coverUrl'],
                map['bannerUrl'],
                map['banner_url'],
              ]),
              roleLabel: divisionRoleLabel(divisions),
              shopOrDivision:
                  _pickNonEmpty([map['division'], map['department']]) ??
                  'Matrix',
              active: map['active'] == true || accessMap?['matrixActive'] == true,
              isOwner: divisions.contains(19),
              divisions: divisions,
            );
          }
        }
      } else {
        // Seller Sphere: hanya baca `shopId/$shopId` milik aktor + `users/$uid`.
        final shopIds = <String>{};
        final initialShop = (widget.initialShopId ?? '').trim();
        if (initialShop.isNotEmpty) shopIds.add(initialShop);

        final primaryShop = (actorAccess?['primaryShopId'] ?? '')
            .toString()
            .trim();
        if (primaryShop.isNotEmpty) shopIds.add(primaryShop);

        for (final key in const ['ownedShops', 'sellerShops']) {
          final rawMap = actorAccess?[key];
          if (rawMap is Map) {
            for (final entry in rawMap.entries) {
              final id = entry.key.toString().trim();
              if (id.isNotEmpty && entry.value == true) shopIds.add(id);
            }
          }
        }

        for (final shopId in shopIds) {
          final shopMap = await rtdbService
              .getMap('shopId/$shopId')
              .catchError((_) => null);
          if (shopMap == null || shopMap.isEmpty) continue;

          final ownerUid =
              _pickNonEmpty([shopMap['ownerUid'], shopMap['ownerId']]) ?? '';
          final shopActive = shopMap['active'] != false;
          if (ownerUid.isNotEmpty && ownerUid == currentUid) {
            canRecruit = true;
          }

          Set<int> readSellerDivs(Map<String, dynamic>? access, String sId) {
            final raw = access?['sellerDivisions'];
            if (raw is Map && raw[sId] != null) {
              return normalizeDivisionsWithBasic(parseDivisionIds(raw[sId]));
            }
            return const <int>{1};
          }

          final seenInShop = <String>{};

          // Pemilik shopId juga ditampilkan sebagai pekerja agar divisinya dapat diatur.
          if (ownerUid.isNotEmpty) {
            final userMap = await getUserSafe(ownerUid);
            final accessMap = await getAccessSafe(ownerUid);
            final divs = Set<int>.from(readSellerDivs(accessMap, shopId))
              ..add(19);

            byKey['seller:$shopId:$ownerUid'] = WorkerDirectoryItem(
              uid: ownerUid,
              employeeId: 'OWNER_$shopId',
              name:
                  _pickNonEmpty([
                    userMap?['displayName'],
                    userMap?['name'],
                    shopMap['ownerName'],
                    shopMap['name'],
                  ]) ??
                  'Owner',
              email: _pickNonEmpty([userMap?['email'], shopMap['email']]) ?? '',
              photoUrl: _pickNonEmpty([
                userMap?['photoUrl'],
                userMap?['photo_url'],
                userMap?['avatarUrl'],
              ]),
              bannerUrl: _pickNonEmpty([
                userMap?['bannerUrl'],
                userMap?['banner_url'],
                userMap?['coverUrl'],
              ]),
              roleLabel: 'Owner',
              shopOrDivision: shopId,
              active: shopActive,
              isOwner: true,
              divisions: normalizeDivisionsWithBasic(divs),
            );
            seenInShop.add(ownerUid);
          }

          final employees = shopMap['employees'];
          if (employees is Map) {
            for (final entry in employees.entries) {
              final raw = entry.value;
              if (raw is! Map) continue;
              final map = Map<String, dynamic>.from(raw);
              final empId = entry.key.toString().trim();
              final uid = _pickNonEmpty([map['uid'], empId]) ?? '';
              if (uid.isEmpty || seenInShop.contains(uid)) continue;

              final userMap = await getUserSafe(uid);
              final accessMap = await getAccessSafe(uid);
              final divs = readSellerDivs(accessMap, shopId);

              byKey['seller:$shopId:$uid'] = WorkerDirectoryItem(
                uid: uid,
                employeeId: empId,
                name:
                    _pickNonEmpty([
                      userMap?['displayName'],
                      userMap?['name'],
                      map['name'],
                      map['displayName'],
                    ]) ??
                    '',
                email: _pickNonEmpty([userMap?['email'], map['email']]) ?? '',
                photoUrl: _pickNonEmpty([
                  userMap?['photoUrl'],
                  userMap?['photo_url'],
                  userMap?['avatarUrl'],
                  map['photoUrl'],
                  map['photo_url'],
                ]),
                bannerUrl: _pickNonEmpty([
                  userMap?['bannerUrl'],
                  userMap?['banner_url'],
                  userMap?['coverUrl'],
                  map['bannerUrl'],
                  map['banner_url'],
                ]),
                roleLabel:
                    _pickNonEmpty([map['role']]) ?? 'Seller Staff',
                shopOrDivision: shopId,
                active: map['active'] == true,
                isOwner: divs.contains(19),
                divisions: divs,
              );
              seenInShop.add(uid);
            }
          }

          final workers = shopMap['workers'];
          if (workers is Map) {
            for (final entry in workers.entries) {
              final uid = entry.key.toString().trim();
              if (uid.isEmpty || seenInShop.contains(uid)) continue;
              final rawVal = entry.value;
              if (rawVal == false) continue;

              final map = rawVal is Map
                  ? Map<String, dynamic>.from(rawVal)
                  : const <String, dynamic>{};
              final userMap = await getUserSafe(uid);
              final accessMap = await getAccessSafe(uid);
              final divs = readSellerDivs(accessMap, shopId);

              byKey['seller:$shopId:$uid'] = WorkerDirectoryItem(
                uid: uid,
                employeeId: uid,
                name:
                    _pickNonEmpty([
                      userMap?['displayName'],
                      userMap?['name'],
                      map['name'],
                      map['displayName'],
                    ]) ??
                    '',
                email: _pickNonEmpty([userMap?['email'], map['email']]) ?? '',
                photoUrl: _pickNonEmpty([
                  userMap?['photoUrl'],
                  userMap?['photo_url'],
                  userMap?['avatarUrl'],
                  map['photoUrl'],
                ]),
                bannerUrl: _pickNonEmpty([
                  userMap?['bannerUrl'],
                  userMap?['banner_url'],
                  userMap?['coverUrl'],
                ]),
                roleLabel:
                    _pickNonEmpty([map['role']]) ?? 'Seller Staff',
                shopOrDivision: shopId,
                active: map['active'] != false,
                isOwner: divs.contains(19),
                divisions: divs,
              );
              seenInShop.add(uid);
            }
          }
        }
      }

      final list = byKey.values.toList()
        ..sort((a, b) {
          if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
          return a.displayTitle.toLowerCase().compareTo(
            b.displayTitle.toLowerCase(),
          );
        });

      if (!mounted) return;
      setState(() {
        _workers = list;
        _canRecruitWorker = canRecruit;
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

  Future<void> _openWorkerDetail(WorkerDirectoryItem worker) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ManagementDetailScreen(
          initialTargetUid: worker.uid,
          initialShopId: _allowMatrixScope ? null : worker.shopOrDivision,
          appSource: widget.appSource,
        ),
      ),
    );
    if (mounted) unawaited(_loadWorkers());
  }

  Future<void> _handleScanQrAddWorker() async {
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
      final nowIso = DateTime.now().toIso8601String();
      if (_allowMatrixScope) {
        await rtdbService.updateData('uid_access/$uid', <String, Object?>{
          'uid': uid,
          'matrixActive': true,
          'divisions/1': true,
          'updatedAt': nowIso,
        });
      } else if (shopId.isNotEmpty) {
        await rtdbService.setData('uid_access/$uid/sellerShops/$shopId', true);
        await rtdbService.setData(
          'uid_access/$uid/sellerDivisions/$shopId/1',
          true,
        );
        await rtdbService.setData('shopId/$shopId/workers/$uid', true);
      }

      if (!mounted) return;
      showCenterSnackBar(context, 'Pekerja ($uid) berhasil ditambahkan.');
      await _loadWorkers();
      if (!mounted) return;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => _ManagementDetailScreen(
            initialTargetUid: uid,
            initialShopId: _allowMatrixScope ? null : shopId,
            appSource: widget.appSource,
          ),
        ),
      );
      if (mounted) unawaited(_loadWorkers());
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
      return _ManagementDetailScreen(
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
        onScanQr: () => unawaited(_handleScanQrAddWorker()),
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
        onScanQrAddWorker: () => unawaited(_handleScanQrAddWorker()),
        onWorkerTap: (worker) => unawaited(_openWorkerDetail(worker)),
      ),
    );
  }
}

class _ManagementDetailScreen extends StatefulWidget {
  final String initialTargetUid;
  final String? initialShopId;
  final MatrixAppSource appSource;

  const _ManagementDetailScreen({
    required this.initialTargetUid,
    this.initialShopId,
    required this.appSource,
  });

  @override
  State<_ManagementDetailScreen> createState() =>
      _ManagementDetailScreenState();
}

class _ManagementDetailScreenState extends State<_ManagementDetailScreen> {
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
      return 'Pembagian pekerjaan/divisi operasional (1–16) diatur oleh Manager (Divisi 18). Penunjukan 17/18/19 oleh Super Admin (Divisi 20).';
    }
    final sorted = allowed.toList()..sort();
    return 'Divisi yang boleh diatur: ${sorted.join(', ')} • Terkunci: 1';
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
        '${locked.isNotEmpty ? ' • Terkunci: ${(locked.toList()..sort()).join(', ')}' : ''}';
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
              reason: 'Gagal memuat data UID di ManagementScreen',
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
        await rtdbService.updateData(
          'uid_access/$uid',
          updated.toUidAccessPatch(
            includeMatrixMeta: _canRecruitMatrix,
            includeMatrixDivisions:
                _canRecruitMatrix || _canAssignMatrixDivisions,
            includeSellerMeta: false,
            includeSellerDivisions: false,
          ),
        );
        if (_canRecruitMatrix &&
            empIdRaw.isNotEmpty &&
            !updated.looksLikeSellerEmployeeId) {
          await rtdbService.updateData(
            'matrix/employees/$empIdRaw',
            <String, Object?>{
              'active': updated.matrixActive,
              'updatedAt': DateTime.now().toIso8601String(),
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
        'screen': 'management_screen',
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
