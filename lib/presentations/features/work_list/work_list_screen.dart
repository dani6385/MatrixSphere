import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/work_list_appbar.dart';
import 'widgets/work_list_body.dart';

/// Callback opsional untuk membuka halaman scanner QR (mis. `mobile_scanner`)
/// dan mengembalikan payload mentah hasil scan (JSON string, URL, atau UID).
typedef WorkQrScannerCallback = Future<String?> Function(BuildContext context);

class WorkListScreen extends StatefulWidget {
  final MatrixAppSource appSource;
  final String? defaultShopId;
  final WorkQrScannerCallback? onScanQr;
  final String? targetUid;

  const WorkListScreen({
    super.key,
    this.appSource = MatrixAppSource.matrixSphere,
    this.defaultShopId,
    this.onScanQr,
    this.targetUid,
  });

  @override
  State<WorkListScreen> createState() => _WorkListScreenState();
}

class _WorkListScreenState extends State<WorkListScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final TextEditingController _searchController = TextEditingController();

  List<WorkWorkerItem> _workers = const <WorkWorkerItem>[];
  bool _onlyActive = true;
  bool _isLoading = true;
  bool _isBusy = false;
  bool _canRecruitWorker = false;
  bool _canManageDivisions = false;
  String _actorLabel = 'Divisi 1';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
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
              message: 'Membuka WorkListScreen (${widget.appSource.key})',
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
                'actor_label': _actorLabel,
              },
            ),
          )
          .then(
            (_) => _unifiedService.logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: eventName,
              params: <String, Object?>{
                'actor_label': _actorLabel,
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
      final isSellerPortal = widget.appSource == MatrixAppSource.sellerSphere;
      final currentUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
      String loadedShopSummary = (widget.defaultShopId ?? '').trim();
      bool canRecruit = false;
      bool canManageDivisions = false;

      if (currentUid.isNotEmpty) {
        final actorAccess = await rtdbService
            .getMap('uid_access/$currentUid')
            .catchError((_) => null);
        if (!isSellerPortal) {
          final actorDivs = parseDivisionIds(actorAccess?['divisions']);
          final isMatrixActive = actorAccess?['matrixActive'] == true;
          canRecruit = isMatrixActive && actorDivs.contains(19);
          canManageDivisions =
              isMatrixActive &&
              (actorDivs.contains(18) || actorDivs.contains(20));
        } else {
          final ownedMap = actorAccess?['ownedShops'];
          if (ownedMap is Map && ownedMap.values.any((v) => v == true)) {
            canRecruit = true;
          }
          final sellerDivsMap = actorAccess?['sellerDivisions'];
          if (sellerDivsMap is Map) {
            for (final rawShopDivs in sellerDivsMap.values) {
              final divs = parseDivisionIds(rawShopDivs);
              if (divs.contains(18) || divs.contains(20)) {
                canManageDivisions = true;
                break;
              }
            }
          }
        }
      }

      final userProfileCache = <String, Map<String, dynamic>?>{};
      Future<Map<String, dynamic>?> getUserProfileSafe(String uid) async {
        if (uid.isEmpty) return null;
        if (userProfileCache.containsKey(uid)) return userProfileCache[uid];
        final profile = await rtdbService
            .getMap('users/$uid')
            .catchError((_) => null);
        userProfileCache[uid] = profile;
        return profile;
      }

      if (!isSellerPortal) {
        final matrixEmployees = await rtdbService.getMap('matrix/employees');
        if (matrixEmployees != null) {
          for (final entry in matrixEmployees.entries) {
            final value = entry.value;
            if (value is! Map) continue;
            final map = Map<String, dynamic>.from(value);
            final empId = entry.key.toString().trim();
            final uid = (map['uid'] ?? empId).toString().trim();
            if (uid.isEmpty) continue;

            final profile = await getUserProfileSafe(uid);
            final access = await rtdbService
                .getMap('uid_access/$uid')
                .catchError((_) => null);
            final division = (map['division'] ?? map['department'] ?? 'Matrix')
                .toString()
                .trim();
            final roleLabel = (map['role'] ?? 'Matrix Staff').toString().trim();
            final name = (map['name'] ??
                    map['displayName'] ??
                    profile?['displayName'] ??
                    profile?['fullName'] ??
                    profile?['name'] ??
                    access?['displayName'] ??
                    '')
                .toString()
                .trim();
            final photoUrl = (map['photoUrl'] ??
                    map['photo_url'] ??
                    map['avatarUrl'] ??
                    profile?['photoUrl'] ??
                    profile?['photo_url'] ??
                    profile?['avatarUrl'] ??
                    profile?['photo'])
                ?.toString()
                .trim();
            final bannerUrl = (map['bannerUrl'] ??
                    map['banner_url'] ??
                    profile?['bannerUrl'] ??
                    profile?['banner_url'])
                ?.toString()
                .trim();

            byKey['matrix:$empId'] = WorkWorkerItem(
              uid: uid,
              employeeId: empId,
              name: name,
              photoUrl: (photoUrl?.isNotEmpty ?? false) ? photoUrl : null,
              bannerUrl: (bannerUrl?.isNotEmpty ?? false) ? bannerUrl : null,
              roleLabel: roleLabel.isEmpty ? 'Matrix Staff' : roleLabel,
              shopOrDivision: division.isEmpty ? 'Matrix' : division,
              active: map['active'] == true || access?['matrixActive'] == true,
            );
          }
        }
      }

      final shopIds = <String>{};
      final defaultShop = (widget.defaultShopId ?? '').trim();
      if (defaultShop.isNotEmpty) {
        shopIds.add(defaultShop);
      }

      if (isSellerPortal && currentUid.isNotEmpty) {
        final accessMap = await rtdbService
            .getMap('uid_access/$currentUid')
            .catchError((_) => null);
        final primaryShop = (accessMap?['primaryShopId'] ?? '')
            .toString()
            .trim();
        if (primaryShop.isNotEmpty) shopIds.add(primaryShop);

        for (final key in const ['ownedShops', 'sellerShops']) {
          final rawShops = accessMap?[key];
          if (rawShops is Map) {
            for (final entry in rawShops.entries) {
              final id = entry.key.toString().trim();
              if (id.isNotEmpty && entry.value == true) {
                shopIds.add(id);
              }
            }
          }
        }
      }

      if (shopIds.isNotEmpty) {
        loadedShopSummary = shopIds.join(',');
      }

      for (final shopId in shopIds) {
        final shopMap = await rtdbService
            .getMap('shopId/$shopId')
            .catchError((_) => null);
        if (shopMap == null || shopMap.isEmpty) continue;

        final ownerUid = (shopMap['ownerUid'] ?? shopMap['ownerId'] ?? '')
            .toString()
            .trim();
        final shopActive = shopMap['active'] != false;
        final shopStatus = shopMap['status']?.toString().trim();
        final seenUidsInShop = <String>{};
        if (isSellerPortal && ownerUid.isNotEmpty && ownerUid == currentUid) {
          canRecruit = true;
        }

        // Pemilik shopId juga ditampilkan sebagai pekerja agar dapat diatur
        // divisinya sesuai aturan divisi yang diperbolehkan.
        if (ownerUid.isNotEmpty) {
          final ownerProfile = await getUserProfileSafe(ownerUid);
          final ownerName =
              (ownerProfile?['displayName'] ??
                      ownerProfile?['name'] ??
                      shopMap['ownerName'] ??
                      shopMap['name'] ??
                      '')
                  .toString()
                  .trim();
          final ownerPhoto =
              (ownerProfile?['photoUrl'] ?? ownerProfile?['photo_url'])
                  ?.toString()
                  .trim();
          final ownerBanner =
              (ownerProfile?['bannerUrl'] ?? ownerProfile?['banner_url'])
                  ?.toString()
                  .trim();

          byKey['seller:$shopId:$ownerUid'] = WorkWorkerItem(
            uid: ownerUid,
            employeeId: 'OWNER_$shopId',
            name: ownerName.isNotEmpty ? ownerName : 'Owner ($ownerUid)',
            photoUrl: (ownerPhoto?.isNotEmpty ?? false) ? ownerPhoto : null,
            bannerUrl: (ownerBanner?.isNotEmpty ?? false) ? ownerBanner : null,
            roleLabel: 'Owner',
            shopOrDivision: shopId,
            active: shopActive,
            sellerStatusLabel: shopStatus,
          );
          seenUidsInShop.add(ownerUid);
        }

        final sellerEmployees = shopMap['employees'];
        if (sellerEmployees is Map) {
          for (final entry in sellerEmployees.entries) {
            final value = entry.value;
            if (value is! Map) continue;
            final map = Map<String, dynamic>.from(value);
            final empId = entry.key.toString().trim();
            final uid = (map['uid'] ?? empId).toString().trim();
            if (uid.isEmpty) continue;

            final isOwner = ownerUid.isNotEmpty && uid == ownerUid;
            final profile = await getUserProfileSafe(uid);
            final name =
                (map['name'] ??
                        map['displayName'] ??
                        profile?['displayName'] ??
                        profile?['name'] ??
                        '')
                    .toString()
                    .trim();
            final photoUrl =
                (map['photoUrl'] ??
                        map['photo_url'] ??
                        profile?['photoUrl'] ??
                        profile?['photo_url'])
                    ?.toString()
                    .trim();
            final bannerUrl =
                (map['bannerUrl'] ??
                        map['banner_url'] ??
                        profile?['bannerUrl'] ??
                        profile?['banner_url'])
                    ?.toString()
                    .trim();

            byKey['seller:$shopId:$uid'] = WorkWorkerItem(
              uid: uid,
              employeeId: empId,
              name: name,
              photoUrl: (photoUrl?.isNotEmpty ?? false) ? photoUrl : null,
              bannerUrl: (bannerUrl?.isNotEmpty ?? false) ? bannerUrl : null,
              roleLabel: isOwner
                  ? 'Owner'
                  : (map['role'] ?? 'Seller Staff').toString().trim(),
              shopOrDivision: shopId,
              active: map['active'] == true || isOwner,
              sellerStatusLabel: map['status']?.toString().trim() ?? shopStatus,
            );
            seenUidsInShop.add(uid);
          }
        }

        final shopWorkers = shopMap['workers'];
        if (shopWorkers is Map) {
          for (final entry in shopWorkers.entries) {
            final workerUid = entry.key.toString().trim();
            if (workerUid.isEmpty || seenUidsInShop.contains(workerUid)) {
              continue;
            }
            final rawVal = entry.value;
            if (rawVal == false) continue;

            final workerMap = rawVal is Map
                ? Map<String, dynamic>.from(rawVal)
                : const <String, dynamic>{};
            final profile = await getUserProfileSafe(workerUid);
            final name =
                (workerMap['name'] ??
                        workerMap['displayName'] ??
                        profile?['displayName'] ??
                        profile?['name'] ??
                        '')
                    .toString()
                    .trim();
            final photoUrl =
                (workerMap['photoUrl'] ??
                        workerMap['photo_url'] ??
                        profile?['photoUrl'] ??
                        profile?['photo_url'])
                    ?.toString()
                    .trim();
            final bannerUrl =
                (workerMap['bannerUrl'] ??
                        workerMap['banner_url'] ??
                        profile?['bannerUrl'] ??
                        profile?['banner_url'])
                    ?.toString()
                    .trim();

            byKey['seller:$shopId:$workerUid'] = WorkWorkerItem(
              uid: workerUid,
              employeeId: workerUid,
              name: name.isNotEmpty ? name : 'Pekerja ($workerUid)',
              photoUrl: (photoUrl?.isNotEmpty ?? false) ? photoUrl : null,
              bannerUrl: (bannerUrl?.isNotEmpty ?? false) ? bannerUrl : null,
              roleLabel: (workerMap['role'] ?? 'Seller Staff')
                  .toString()
                  .trim(),
              shopOrDivision: shopId,
              active: workerMap['active'] != false,
              sellerStatusLabel:
                  workerMap['status']?.toString().trim() ?? shopStatus,
            );
            seenUidsInShop.add(workerUid);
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
        _canRecruitWorker = canRecruit;
        _canManageDivisions = canManageDivisions;
        _actorLabel = canRecruit
            ? 'Owner (D19)'
            : (isSellerPortal ? 'Seller Staff' : 'Matrix Staff');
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
                'shop_id': loadedShopSummary,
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

  Future<void> _handleScanQrAddWorker() async {
    if (!_canRecruitWorker) {
      _showSnackBar(
        widget.appSource == MatrixAppSource.sellerSphere
            ? 'Hanya Owner shopId (Divisi 19) yang dapat merekrut pekerja.'
            : 'Hanya Owner Matrix (Divisi 19) yang dapat merekrut pekerja.',
        isError: true,
      );
      return;
    }

    String? rawPayload;
    if (widget.onScanQr != null) {
      rawPayload = await widget.onScanQr!(context);
    } else {
      rawPayload = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const QrScanPage()),
      );
      rawPayload ??= await _showQrFallbackDialog();
    }

    if (rawPayload == null || rawPayload.trim().isEmpty || !mounted) return;

    final parsed = parseUserQrPayload(rawPayload);
    final uid = parsed?.uid ?? '';
    if (uid.isEmpty) {
      _showSnackBar('QR tidak memuat UID pekerja yang valid.', isError: true);
      return;
    }

    final shopId = (parsed?.shopId?.isNotEmpty ?? false)
        ? parsed!.shopId!
        : (widget.defaultShopId ?? '').trim();
    final empId = parsed?.employeeId ?? '';
    final name = parsed?.name ?? '';

    setState(() => _isBusy = true);
    try {
      final nowIso = DateTime.now().toIso8601String();
      if (widget.appSource == MatrixAppSource.sellerSphere) {
        if (shopId.isNotEmpty) {
          await rtdbService.setData('uid_access/$uid/sellerShops/$shopId', true);
          await rtdbService.setData(
            'uid_access/$uid/sellerDivisions/$shopId/1',
            true,
          );
        }
      } else {
        final empKey = empId.isNotEmpty ? empId : uid;
        final userMap = await rtdbService
            .getMap('users/$uid')
            .catchError((_) => null);
        final resolvedName = name.isNotEmpty
            ? name
            : (userMap?['displayName'] ?? userMap?['name'] ?? '')
                  .toString()
                  .trim();
        final resolvedEmail = (userMap?['email'] ?? '').toString().trim();

        await rtdbService.updateData('uid_access/$uid', <String, Object?>{
          'uid': uid,
          if (resolvedName.isNotEmpty) 'displayName': resolvedName,
          'matrixEmployeeId': empKey,
          'matrixActive': true,
          if (shopId.isNotEmpty) 'sellerShops/$shopId': true,
          'divisions/1': true,
          'updatedAt': nowIso,
        });

        await rtdbService.updateData(
          'matrix/employees/$empKey',
          <String, Object?>{
            'uid': uid,
            'employeeId': empKey,
            if (resolvedName.isNotEmpty) ...{
              'displayName': resolvedName,
              'name': resolvedName,
            },
            if (resolvedEmail.isNotEmpty) 'email': resolvedEmail,
            'active': true,
            'updatedAt': nowIso,
          },
        );
      }

      if (shopId.isNotEmpty) {
        final workerKey = empId.isNotEmpty ? empId : uid;
        await rtdbService.setData('shopId/$shopId/workers/$uid', true);
        await rtdbService.updateData(
          'shopId/$shopId/employees/$workerKey',
          <String, Object?>{
            'uid': uid,
            if (name.isNotEmpty) 'name': name,
            'active': true,
            'status': 'pending_qr',
            'updatedAt': nowIso,
          },
        );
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
                'actor_label': _actorLabel,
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
      await AppNavigation.pushToManagement(
        context,
        targetUid: uid,
        shopId: shopId.isNotEmpty ? shopId : null,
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

  void _showWorkerBannerPreview(WorkWorkerItem worker) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;
        final hasBanner =
            worker.bannerUrl != null && worker.bannerUrl!.trim().isNotEmpty;
        final hasPhoto =
            worker.photoUrl != null && worker.photoUrl!.trim().isNotEmpty;

        return Dialog(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 170,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [colorScheme.primary, colorScheme.tertiary],
                        ),
                      ),
                      child: hasBanner
                          ? Image.network(
                              worker.bannerUrl!.trim(),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            )
                          : null,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.15),
                            Colors.black.withValues(alpha: 0.65),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filledTonal(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      bottom: 14,
                      child: CircleAvatar(
                        radius: 38,
                        backgroundColor: colorScheme.primaryContainer,
                        backgroundImage: hasPhoto
                            ? NetworkImage(worker.photoUrl!.trim())
                            : null,
                        child: !hasPhoto
                            ? const Icon(Icons.person_rounded, size: 36)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      worker.name.trim().isNotEmpty
                          ? worker.name.trim()
                          : 'Pekerja (${worker.uid})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${worker.roleLabel} • ${worker.shopOrDivision}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              AppNavigation.pushToUserProfile(context);
                            },
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: const Text('User Profile'),
                          ),
                        ),
                        if (_canManageDivisions) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.of(dialogContext).pop();
                                _openWorkerManagement(worker);
                              },
                              icon: const Icon(Icons.edit_rounded),
                              label: const Text('Kelola Divisi'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openWorkerManagement(WorkWorkerItem worker) {
    AppNavigation.pushToManagement(
      context,
      targetUid: worker.uid,
      shopId: widget.appSource == MatrixAppSource.sellerSphere
          ? worker.shopOrDivision
          : null,
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final canAddWorker = _canRecruitWorker;

    return Scaffold(
      appBar: WorkListAppBar(
        title: 'Daftar Pekerja',
        subtitle: _actorLabel,
        isBusy: _isLoading || _isBusy,
        canAddWorker: canAddWorker,
        onRefresh: () => unawaited(_loadWorkers()),
        onScanQrAddWorker: () => unawaited(_handleScanQrAddWorker()),
        onOpenManagement: _canManageDivisions
            ? () => AppNavigation.pushToManagement(
                context,
                shopId: widget.appSource == MatrixAppSource.sellerSphere
                    ? widget.defaultShopId
                    : null,
              )
            : null,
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
        onAvatarTap: _showWorkerBannerPreview,
        onWorkerTap: _canManageDivisions
            ? _openWorkerManagement
            : _showWorkerBannerPreview,
      ),
    );
  }
}
