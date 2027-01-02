import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:matrix_sphere/presentations/features/chats/widgets/contact_picker_sheet.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'approval_worker_log_screen.dart';
import 'shop_id_approval_detail_screen.dart';

class SystemCaseItem {
  final String id;
  final String title;
  final String subtitle;
  final String module; // Shop Sphere, Seller Sphere, Admin Mikrotik, Client Connect
  final String status; // Pending, Ditinjau, Disetujui, Ditolak, Banned, Selesai
  final String timestamp;
  final String? badgeText;
  final String? shopId;
  final String? ownerUid;
  final String? actionByUid;
  final String? actionReason;

  const SystemCaseItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.module,
    required this.status,
    required this.timestamp,
    this.badgeText,
    this.shopId,
    this.ownerUid,
    this.actionByUid,
    this.actionReason,
  });

  bool get isBanned => status.toLowerCase() == 'banned';
}

class ModuleUserUsage {
  final String moduleName;
  final int activeUsers;
  final int totalSessions;
  final Color color;

  const ModuleUserUsage({
    required this.moduleName,
    required this.activeUsers,
    required this.totalSessions,
    required this.color,
  });
}

class _ShopApprovalRecord {
  final String shopId;
  final String? ownerUid;
  final String? ownerLabel;
  final String shopName;
  final String status; // Pending, Disetujui, Ditolak, Banned
  final String rawStatus;
  final String? verifiedBy;
  final String? verifiedByLabel;
  final String? verifiedAt;
  final String? salesAccountId;
  final bool hasSellerNode;
  final bool hasSphereNode;

  const _ShopApprovalRecord({
    required this.shopId,
    this.ownerUid,
    this.ownerLabel,
    required this.shopName,
    required this.status,
    required this.rawStatus,
    this.verifiedBy,
    this.verifiedByLabel,
    this.verifiedAt,
    this.salesAccountId,
    this.hasSellerNode = false,
    this.hasSphereNode = false,
  });

  bool get isPending => status.toLowerCase() == 'pending';

  SystemCaseItem toCaseItem() {
    final ownerText = (ownerLabel != null && ownerLabel!.isNotEmpty)
        ? 'Pemilik: $ownerLabel'
        : 'Pemilik: belum tercatat';
    final salesLabel = (salesAccountId != null && salesAccountId!.isNotEmpty)
        ? ' • Sales: $salesAccountId'
        : '';
    final verifierLabel =
        (verifiedByLabel != null && verifiedByLabel!.isNotEmpty)
        ? ' • Oleh: $verifiedByLabel'
        : '';
    final ts = (verifiedAt != null && verifiedAt!.isNotEmpty)
        ? verifiedAt!
        : 'Menunggu peninjauan Divisi 9';

    return SystemCaseItem(
      id: shopId,
      title: '$shopName ($shopId)',
      subtitle: '$ownerText$salesLabel$verifierLabel',
      module: 'Seller Sphere',
      status: status,
      timestamp: ts,
      badgeText: isPending ? 'Perlu Approval' : rawStatus.toUpperCase(),
    );
  }
}

class SystemBody extends StatefulWidget {
  final TabController tabController;
  final List<SystemCaseItem> approvals;
  final List<SystemCaseItem> violations;
  final List<SystemCaseItem> complaints;
  final List<ModuleUserUsage> userUsages;
  final void Function(String id, bool approved)? onDecisionApproval;
  final ValueChanged<String>? onMarkResolved;
  final ValueChanged<SystemCaseItem>? onBanViolation;
  final bool canBanSeller;

  /// Aktifkan sinkronisasi antrean approval toko langsung dari Firebase RTDB
  /// dengan pembatasan akses `DivisionAccess.approval` (Divisi 9).
  final bool enableRtdbApprovalSync;

  const SystemBody({
    super.key,
    required this.tabController,
    this.approvals = const <SystemCaseItem>[],
    required this.violations,
    required this.complaints,
    required this.userUsages,
    this.onDecisionApproval,
    this.onMarkResolved,
    this.onBanViolation,
    this.canBanSeller = false,
    this.enableRtdbApprovalSync = true,
  });

  @override
  State<SystemBody> createState() => _SystemBodyState();
}

class _SystemBodyState extends State<SystemBody> {
  int? _selectedModuleIndex;

  // State sinkronisasi RTDB & akses Divisi 9 (Approval Toko)
  bool _isLoadingApprovals = false;
  bool _isSubmittingDecision = false;
  String? _submittingShopId;
  String? _rtdbError;
  bool _rtdbLoaded = false;
  String _approvalFilter = 'Semua';

  bool _canApproveShops = false;
  Set<int> _userDivisions = const <int>{};
  List<_ShopApprovalRecord> _rtdbApprovals = const <_ShopApprovalRecord>[];
  Map<String, dynamic> _usersDirectory = const <String, dynamic>{};

  StreamSubscription<DatabaseEvent>? _sellerSub;
  StreamSubscription<DatabaseEvent>? _sphereSub;

  @override
  void initState() {
    super.initState();
    if (widget.enableRtdbApprovalSync) {
      unawaited(_initializeApprovalSync());
    }
  }

  @override
  void dispose() {
    _sellerSub?.cancel();
    _sphereSub?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SystemBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedModuleIndex != null &&
        _selectedModuleIndex! >= widget.userUsages.length) {
      _selectedModuleIndex = null;
    }
  }

  Future<void> _initializeApprovalSync() async {
    await Future.wait([
      _refreshDivisionAccess(),
      _loadApprovalsFromRtdb(),
    ]);

    if (!mounted || Firebase.apps.isEmpty) return;

    // Dengarkan perubahan real-time agar antrean approval selalu up-to-date.
    try {
      _sellerSub = FirebaseDatabase.instance
          .ref('shopId')
          .onValue
          .listen((_) => unawaited(_loadApprovalsFromRtdb(silent: true)),
              onError: (_) {});
      _sphereSub = null;
    } catch (_) {
      // Abaikan bila listener real-time tidak didukung / belum diizinkan.
    }
  }

  Future<void> _refreshDivisionAccess() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final divisions = await getUserDivisions(uid: uid);
      final canApprove = await hasDivisionAccess(
        DivisionAccess.approval,
        uid: uid,
      );
      if (!mounted) return;
      setState(() {
        _userDivisions = divisions;
        _canApproveShops = canApprove;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _userDivisions = const <int>{};
        _canApproveShops = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  String? _readNonEmpty(Object? raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _loadApprovalsFromRtdb({bool silent = false}) async {
    if (!widget.enableRtdbApprovalSync || Firebase.apps.isEmpty) return;

    if (!silent && mounted) {
      setState(() {
        _isLoadingApprovals = true;
        _rtdbError = null;
      });
    }

    try {
      final results = await Future.wait<Map<String, dynamic>?>([
        _safeGetMap('shopId'),
        _safeGetMap('approvals/shops'),
        _safeGetMap('users'),
      ]);

      final sellerRoot = results[0] ?? const <String, dynamic>{};
      final sphereRoot = sellerRoot;
      final approvalsRoot = results[1] ?? const <String, dynamic>{};
      final usersRoot = results[2] ?? const <String, dynamic>{};

      String? formatUser(String? uid) {
        final clean = uid?.trim() ?? '';
        if (clean.isEmpty) return null;
        final raw = usersRoot[clean];
        if (raw is Map) {
          final map = Map<String, dynamic>.from(raw);
          final name = _readNonEmpty(map['displayName']) ?? _readNonEmpty(map['name']);
          final username = _readNonEmpty(map['username'])
              ?.replaceFirst(RegExp(r'^@+'), '');
          if (name != null && username != null) return '$name (@$username)';
          if (name != null) return name;
          if (username != null) return '@$username';
          final email = _readNonEmpty(map['email']);
          if (email != null) return email;
        }
        return 'Pengguna';
      }

      final shopIds = <String>{
        ...sellerRoot.keys,
        ...sphereRoot.keys,
        ...approvalsRoot.keys,
      }.where((k) => k.trim().isNotEmpty).toList()
        ..sort();

      const blockedStatuses = <String>{
        'rejected',
        'revoked',
        'suspended',
        'blocked',
        'inactive',
        'banned',
      };
      const approvedStatuses = <String>{'approved', 'verified', 'active'};

      final records = <_ShopApprovalRecord>[];
      for (final shopId in shopIds) {
        final sellerMap = sellerRoot[shopId] is Map
            ? Map<String, dynamic>.from(sellerRoot[shopId] as Map)
            : null;
        final sphereMap = sphereRoot[shopId] is Map
            ? Map<String, dynamic>.from(sphereRoot[shopId] as Map)
            : null;
        final approvalWrapper = approvalsRoot[shopId] is Map
            ? Map<String, dynamic>.from(approvalsRoot[shopId] as Map)
            : null;
        final latestApproval = approvalWrapper?['latestApproval'] is Map
            ? Map<String, dynamic>.from(
                approvalWrapper!['latestApproval'] as Map,
              )
            : null;

        final profileMap = sellerMap?['company_profile'] is Map
            ? Map<String, dynamic>.from(sellerMap!['company_profile'] as Map)
            : null;

        final shopName =
            _readNonEmpty(profileMap?['name']) ??
            _readNonEmpty(profileMap?['companyName']) ??
            _readNonEmpty(sellerMap?['name']) ??
            _readNonEmpty(sellerMap?['shopName']) ??
            _readNonEmpty(sphereMap?['name']) ??
            'Toko $shopId';

        final ownerUid =
            _readNonEmpty(sellerMap?['ownerId']) ??
            _readNonEmpty(sellerMap?['ownerUid']) ??
            _readNonEmpty(sphereMap?['ownerUid']);

        final salesAccountId = _readNonEmpty(sellerMap?['salesAccountId']);

        final latestStatus = _readNonEmpty(latestApproval?['status'])
            ?.toLowerCase();
        final sellerStatus = _readNonEmpty(sellerMap?['status'])?.toLowerCase();
        final sphereStatus = _readNonEmpty(sphereMap?['status'])?.toLowerCase();

        final verifiedBy =
            _readNonEmpty(latestApproval?['approvedByUid']) ??
            _readNonEmpty(sellerMap?['verifiedBy']) ??
            _readNonEmpty(sphereMap?['verifiedBy']);

        final verifiedAt =
            _readNonEmpty(latestApproval?['approvedAt']) ??
            _readNonEmpty(sellerMap?['verifiedAt']) ??
            _readNonEmpty(sphereMap?['verifiedAt']);

        final isExplicitPending =
            latestStatus == 'pending' ||
            (latestStatus == null &&
                (sellerStatus == 'pending' || sphereStatus == 'pending'));

        final isBanned =
            latestStatus == 'banned' ||
            sellerStatus == 'banned' ||
            sphereStatus == 'banned';

        final isRejected =
            !isBanned &&
            ((latestStatus != null &&
                    blockedStatuses.contains(latestStatus)) ||
                (sellerStatus != null &&
                    blockedStatuses.contains(sellerStatus)) ||
                (sphereStatus != null &&
                    blockedStatuses.contains(sphereStatus)) ||
                (!isExplicitPending && sellerMap?['active'] == false));

        final isApproved =
            !isBanned &&
            !isRejected &&
            ((latestStatus != null &&
                    approvedStatuses.contains(latestStatus)) ||
                latestApproval?['approved'] == true ||
                sellerMap?['verified'] == true ||
                sphereMap?['verified'] == true);

        final String displayStatus;
        final String rawStatus;
        if (isBanned) {
          displayStatus = 'Banned';
          rawStatus = 'banned';
        } else if (isRejected) {
          displayStatus = 'Ditolak';
          rawStatus = latestStatus ?? sellerStatus ?? sphereStatus ?? 'rejected';
        } else if (isApproved) {
          displayStatus = 'Disetujui';
          rawStatus = latestStatus ?? sellerStatus ?? sphereStatus ?? 'approved';
        } else {
          displayStatus = 'Pending';
          rawStatus = latestStatus ?? sellerStatus ?? sphereStatus ?? 'pending';
        }

        records.add(
          _ShopApprovalRecord(
            shopId: shopId,
            ownerUid: ownerUid,
            ownerLabel: formatUser(ownerUid),
            shopName: shopName,
            status: displayStatus,
            rawStatus: rawStatus,
            verifiedBy: verifiedBy,
            verifiedByLabel: formatUser(verifiedBy),
            verifiedAt: verifiedAt,
            salesAccountId: salesAccountId,
            hasSellerNode: sellerMap != null,
            hasSphereNode: sphereMap != null,
          ),
        );
      }

      // Urutkan agar status Pending selalu tampil paling atas.
      int priority(String status) => switch (status.toLowerCase()) {
            'pending' => 0,
            'ditolak' => 1,
            _ => 2,
          };
      records.sort((a, b) {
        final p = priority(a.status).compareTo(priority(b.status));
        return p != 0 ? p : a.shopId.compareTo(b.shopId);
      });

      if (!mounted) return;
      setState(() {
        _rtdbApprovals = records;
        _usersDirectory = usersRoot;
        _rtdbLoaded = true;
        _isLoadingApprovals = false;
        _rtdbError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingApprovals = false;
        _rtdbError = 'Gagal memuat antrean approval RTDB: $e';
      });
    }
  }

  Future<void> _openShopDetail(_ShopApprovalRecord record) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ShopIdApprovalDetailScreen(
          shopId: record.shopId,
          initialShopName: record.shopName,
          initialOwnerUid: record.ownerUid,
        ),
      ),
    );
    if (!mounted) return;
    await _loadApprovalsFromRtdb(silent: true);
  }

  Future<void> _handleRtdbApprovalDecision(
    _ShopApprovalRecord record,
    bool approved,
  ) async {
    if (_isSubmittingDecision) return;

    // Verifikasi ulang izin Divisi 9 (Approval Toko) secara live dari RTDB.
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (actorUid.isEmpty) {
      _showSnack('Silakan login terlebih dahulu untuk melakukan approval.');
      return;
    }

    final allowed = await hasDivisionAccess(
      DivisionAccess.approval,
      uid: actorUid,
    );
    if (!mounted) return;
    setState(() => _canApproveShops = allowed);

    if (!allowed) {
      _showSnack(
        'Akses ditolak: hanya ${DivisionAccess.labelOf(DivisionAccess.approval)} '
        'dengan minimal $minRequiredDivisionsPerUid divisi aktif yang dapat '
        'melakukan approval toko.',
        isError: true,
      );
      return;
    }

    final note = await _showDecisionConfirmDialog(record, approved);
    if (note == null || !mounted) return;

    setState(() {
      _isSubmittingDecision = true;
      _submittingShopId = record.shopId;
    });

    final nowIso = DateTime.now().toIso8601String();
    final approvalId = 'apr_${DateTime.now().millisecondsSinceEpoch}';
    final statusWord = approved ? 'approved' : 'rejected';
    final shopStatus = approved ? 'active' : 'rejected';
    int succeededWrites = 0;

    try {
      // 1. Update status verifikasi di shopId/{shopId}
      try {
        await rtdbService.updateData('shopId/${record.shopId}', {
          'verified': approved,
          'active': approved,
          'status': shopStatus,
          'verifiedAt': nowIso,
          'verifiedBy': actorUid,
          if (note.isNotEmpty) 'approvalNote': note,
        });
        succeededWrites++;
      } catch (_) {}

      if (record.salesAccountId != null && record.salesAccountId!.isNotEmpty) {
        try {
          final owner = record.ownerUid;
          await rtdbService.updateData(
            'shopId/${record.shopId}/sales_accounts',
            {
              'accountId': record.salesAccountId,
              if (owner != null && owner.isNotEmpty) 'ownerUid': owner,
              'status': shopStatus,
              'active': approved,
              'verified': approved,
              'canUploadVoucherSales': approved,
              'updatedAt': nowIso,
              if (owner != null && owner.isNotEmpty)
                'members/$owner': {
                  'active': approved,
                  'verified': approved,
                  'canUploadVoucherSales': approved,
                },
            },
          );
        } catch (_) {}
      }

      // 3. Sinkronkan approvals/users & uid_access milik owner bila tercatat
      final ownerUid = record.ownerUid;
      if (ownerUid != null && ownerUid.isNotEmpty) {
        try {
          await rtdbService.updateData('approvals/users/$ownerUid', {
            'shopId': record.shopId,
            'ownerUid': ownerUid,
            'status': statusWord,
            'approved': approved,
            'verified': approved,
            'approvedByUid': actorUid,
            'approvedAt': nowIso,
            if (note.isNotEmpty) 'note': note,
          });
          succeededWrites++;
        } catch (_) {}

        try {
          final uidUpdates = <String, Object?>{
            'verified': approved,
            'updatedAt': nowIso,
            if (approved) ...{
              'primaryShopId': record.shopId,
              'ownedShops/${record.shopId}': true,
              'sellerShops/${record.shopId}': true,
            },
          };
          await rtdbService.updateData('uid_access/$ownerUid', uidUpdates);
        } catch (_) {}
      }

      // 4. Catat audit trail di approvals/shops/{shopId} (opsional sesuai rules investigasi)
      try {
        await rtdbService.setData(
          'approvals/shops/${record.shopId}/history/$approvalId',
          {
            'shopId': record.shopId,
            'approvedByUid': actorUid,
            'approvedAt': ServerValue.timestamp,
            'status': statusWord,
            if (note.isNotEmpty) 'note': note,
          },
        );
      } catch (_) {}

      try {
        await rtdbService.setData(
          'approvals/shops/${record.shopId}/latestApproval',
          {
            'shopId': record.shopId,
            'approvedByUid': actorUid,
            'approvedAt': nowIso,
            'status': statusWord,
            'approved': approved,
            if (note.isNotEmpty) 'note': note,
          },
        );
      } catch (_) {}

      if (succeededWrites == 0) {
        throw StateError(
          'Tidak ada path approval RTDB yang berhasil ditulis. Periksa aturan akses database.',
        );
      }

      widget.onDecisionApproval?.call(record.shopId, approved);
      await _loadApprovalsFromRtdb(silent: true);

      if (!mounted) return;
      _showSnack(
        approved
            ? 'Toko "${record.shopName}" (${record.shopId}) berhasil disetujui.'
            : 'Toko "${record.shopName}" (${record.shopId}) ditolak.',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menyimpan keputusan approval: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingDecision = false;
          _submittingShopId = null;
        });
      }
    }
  }

  Future<String?> _showDecisionConfirmDialog(
    _ShopApprovalRecord record,
    bool approved,
  ) async {
    final noteCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approved ? 'Setujui Toko?' : 'Tolak Toko?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${record.shopName} (${record.shopId})\n'
              'Status saat ini: ${record.status}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: approved
                    ? 'Catatan approval (opsional)'
                    : 'Alasan penolakan (opsional)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(noteCtrl.text.trim()),
            child: Text(approved ? 'Setujui' : 'Tolak'),
          ),
        ],
      ),
    );
    noteCtrl.dispose();
    return result;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  String _formatActionBy(String uid) {
    final raw = _usersDirectory[uid];
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final name = _readNonEmpty(map['displayName']) ?? _readNonEmpty(map['name']);
      final username = _readNonEmpty(map['username'])
          ?.replaceFirst(RegExp(r'^@+'), '');
      if (name != null && username != null) return '$name (@$username)';
      if (name != null) return name;
      if (username != null) return '@$username';
      final email = _readNonEmpty(map['email']);
      if (email != null) return email;
    }
    return 'Pekerja Matrix';
  }

  double _bottomNavPadding(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return bottomInset + 96.0;
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'disetujui':
        return Colors.green;
      case 'ditinjau':
        return Colors.blue;
      case 'banned':
        return Colors.red.shade900;
      case 'ditolak':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  void _handleChartTap(TapDownDetails details, Size size, int count) {
    if (count == 0 || size.width <= 0) return;
    final step = size.width / count;
    final index = (details.localPosition.dx / step).floor().clamp(0, count - 1);
    setState(() => _selectedModuleIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: widget.tabController,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.verified_user), text: 'Approval'),
              Tab(icon: Icon(Icons.gavel), text: 'Pelanggaran'),
              Tab(icon: Icon(Icons.support_agent), text: 'Komplain'),
              Tab(icon: Icon(Icons.groups), text: 'Grafik User'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: widget.tabController,
            children: [
              _buildApprovalTab(context),
              _buildViolationTab(context),
              _buildCaseListTab(
                context: context,
                items: widget.complaints,
                emptyMessage: 'Tidak ada komplenan pelanggan.',
                showResolveAction: true,
              ),
              _buildUserUsageTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivisionAccessBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pendingCount = _rtdbApprovals.where((r) => r.isPending).length;
    final divListText = _userDivisions.isEmpty
        ? '-'
        : (_userDivisions.toList()..sort()).join(', ');

    final Color accent = _canApproveShops ? Colors.green : Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: accent.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: accent.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              _canApproveShops ? Icons.verified_user : Icons.lock_outline,
              color: accent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _canApproveShops
                        ? 'Akses Approval Aktif (${DivisionAccess.labelOf(DivisionAccess.approval)})'
                        : 'Mode Lihat Saja — Memerlukan ${DivisionAccess.labelOf(DivisionAccess.approval)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Divisi Anda: [$divListText] • '
                    '${_rtdbLoaded ? "$pendingCount pending / ${_rtdbApprovals.length} toko RTDB" : "Menyinkronkan RTDB..."}',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Sinkronkan ulang RTDB',
              onPressed: _isLoadingApprovals
                  ? null
                  : () {
                      unawaited(_refreshDivisionAccess());
                      unawaited(_loadApprovalsFromRtdb());
                    },
              icon: _isLoadingApprovals
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovalTab(BuildContext context) {
    final useRtdbData = widget.enableRtdbApprovalSync;

    final filteredRtdb = _rtdbApprovals.where((r) {
      if (_approvalFilter == 'Semua') return true;
      return r.status.toLowerCase() == _approvalFilter.toLowerCase();
    }).toList();

    final fallbackItems = widget.approvals.where((r) {
      if (_approvalFilter == 'Semua') return true;
      return r.status.toLowerCase() == _approvalFilter.toLowerCase();
    }).toList();

    return RefreshIndicator(
      onRefresh: () async {
        await _refreshDivisionAccess();
        await _loadApprovalsFromRtdb();
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
        children: [
          if (widget.enableRtdbApprovalSync) _buildDivisionAccessBanner(context),
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: ListTile(
              dense: true,
              leading: Icon(
                Icons.fact_check_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text(
                'Log Approval Pekerja Matrix',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              subtitle: const Text(
                'Daftar pekerja Divisi 9 & approver untuk tiap toko',
                style: TextStyle(fontSize: 11),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => unawaited(
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const ApprovalWorkerLogScreen(),
                  ),
                ),
              ),
            ),
          ),
          if (_rtdbError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _rtdbError!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Pending', 'Disetujui', 'Ditolak', 'Banned'].map((label) {
                final selected = _approvalFilter == label;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => _approvalFilter = label),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          if (_isLoadingApprovals && !_rtdbLoaded)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (useRtdbData) ...[
            if (filteredRtdb.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    _rtdbApprovals.isEmpty
                        ? 'Tidak ada antrean approval di RTDB.'
                        : 'Tidak ada toko pada filter ini.',
                  ),
                ),
              )
            else
              ...filteredRtdb.map((record) {
                final item = record.toCaseItem();
                final color = _statusColor(item.status);
                final isBusy =
                    _isSubmittingDecision && _submittingShopId == record.shopId;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => unawaited(_openShopDetail(record)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Chip(
                                label: Text(item.module),
                                visualDensity: VisualDensity.compact,
                              ),
                              if (item.badgeText != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.badgeText!,
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                item.status,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(item.subtitle),
                          const SizedBox(height: 6),
                          Text(
                            item.timestamp,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          if (record.isPending) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: (_canApproveShops && !isBusy)
                                      ? () => _handleRtdbApprovalDecision(
                                            record,
                                            false,
                                          )
                                      : null,
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Tolak'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: (_canApproveShops && !isBusy)
                                      ? () => _handleRtdbApprovalDecision(
                                            record,
                                            true,
                                          )
                                      : null,
                                  icon: isBusy
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.check, size: 18),
                                  label: const Text('Setujui'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ] else if (fallbackItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(child: Text('Tidak ada antrean approval.')),
            )
          else
            ...fallbackItems.map((item) {
              final color = _statusColor(item.status);
              final isPending = item.status.toLowerCase() == 'pending';

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Chip(
                            label: Text(item.module),
                            visualDensity: VisualDensity.compact,
                          ),
                          const Spacer(),
                          Text(
                            item.status,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(item.subtitle),
                      const SizedBox(height: 6),
                      Text(
                        item.timestamp,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      if (isPending && widget.onDecisionApproval != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: (!widget.enableRtdbApprovalSync ||
                                      _canApproveShops)
                                  ? () => widget.onDecisionApproval!(
                                        item.id,
                                        false,
                                      )
                                  : null,
                              icon: const Icon(Icons.close, size: 18),
                              label: const Text('Tolak'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: (!widget.enableRtdbApprovalSync ||
                                      _canApproveShops)
                                  ? () => widget.onDecisionApproval!(
                                        item.id,
                                        true,
                                      )
                                  : null,
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text('Setujui'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildViolationTab(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = widget.canBanSeller ? Colors.red : Colors.orange;
    final items = widget.violations;

    return ListView(
      padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 0,
          color: accent.withValues(alpha: 0.09),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: accent.withValues(alpha: 0.40)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  widget.canBanSeller
                      ? Icons.gavel_rounded
                      : Icons.lock_outline_rounded,
                  color: accent,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.canBanSeller
                            ? 'Akses Penindakan Aktif (${DivisionAccess.labelOf(DivisionAccess.violationReview)})'
                            : 'Mode Lihat Saja — Memerlukan ${DivisionAccess.labelOf(DivisionAccess.violationReview)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Seller yang terbukti melanggar ditindak Banned melalui tab ini.',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('Tidak ada data pelanggaran toko.')),
          )
        else
          ...items.map((item) {
            final color = _statusColor(item.status);
            final isSeller =
                item.module.toLowerCase().contains('seller') ||
                (item.shopId != null && item.shopId!.isNotEmpty);
            final canResolve =
                !item.isBanned && item.status.toLowerCase() != 'selesai';

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Chip(
                          label: Text(item.module),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (item.badgeText != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              item.badgeText!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        Text(
                          item.status,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(item.subtitle),
                    if (item.isBanned &&
                        (item.actionByUid != null ||
                            item.actionReason != null)) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ditindak Banned'
                                '${item.actionByUid != null ? ' • Oleh: ${_formatActionBy(item.actionByUid!)}' : ''}'
                                '${item.actionReason != null ? '\nAlasan: ${item.actionReason}' : ''}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.red.shade900,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (item.actionByUid != null &&
                                item.actionByUid !=
                                    FirebaseAuth.instance.currentUser?.uid
                                        .trim())
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Chat penindak',
                                icon: Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 16,
                                  color: Colors.red.shade900,
                                ),
                                onPressed: () {
                                  final user =
                                      FirebaseAuth.instance.currentUser;
                                  final myUid = user?.uid.trim() ?? '';
                                  if (myUid.isEmpty) return;
                                  final myName =
                                      (user?.displayName?.trim().isNotEmpty ==
                                          true)
                                      ? user!.displayName!.trim()
                                      : (user?.email?.trim() ?? 'Pengguna');
                                  unawaited(
                                    openDirectChat(
                                      context,
                                      currentUserId: myUid,
                                      currentUserName: myName,
                                      peerId: item.actionByUid!,
                                      peerName: _formatActionBy(
                                        item.actionByUid!,
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.timestamp,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        if (canResolve && widget.onMarkResolved != null)
                          TextButton.icon(
                            onPressed: () => widget.onMarkResolved!(item.id),
                            icon: const Icon(Icons.task_alt, size: 16),
                            label: const Text('Selesai'),
                          ),
                        if (isSeller &&
                            !item.isBanned &&
                            widget.onBanViolation != null) ...[
                          const SizedBox(width: 6),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade800,
                              foregroundColor: Colors.white,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: widget.canBanSeller
                                ? () => widget.onBanViolation!(item)
                                : null,
                            icon: const Icon(Icons.block_rounded, size: 16),
                            label: const Text('Tindak Banned'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCaseListTab({
    required BuildContext context,
    required List<SystemCaseItem> items,
    required String emptyMessage,
    required bool showResolveAction,
  }) {
    if (items.isEmpty) {
      return Center(child: Text(emptyMessage));
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(12, 12, 12, _bottomNavPadding(context)),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final color = _statusColor(item.status);
        final canResolve =
            showResolveAction && item.status.toLowerCase() != 'selesai';

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(item.module),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (item.badgeText != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.badgeText!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      item.status,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(item.subtitle),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.timestamp,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (canResolve && widget.onMarkResolved != null)
                      TextButton.icon(
                        onPressed: () => widget.onMarkResolved!(item.id),
                        icon: const Icon(Icons.task_alt, size: 18),
                        label: const Text('Tandai Selesai'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildUserUsageTab(BuildContext context) {
    final usages = widget.userUsages;
    final totalUsers = usages.fold<int>(0, (sum, e) => sum + e.activeUsers);
    final selectedUsage =
        (_selectedModuleIndex != null &&
            _selectedModuleIndex! >= 0 &&
            _selectedModuleIndex! < usages.length)
        ? usages[_selectedModuleIndex!]
        : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, _bottomNavPadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Grafik Penggunaan User',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Total: $totalUsers User',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    selectedUsage != null
                        ? '${selectedUsage.moduleName}: ${selectedUsage.activeUsers} User Aktif (${selectedUsage.totalSessions} Sesi)'
                        : 'Ketuk batang aplikasi untuk melihat detail penggunaan',
                    style: TextStyle(
                      fontSize: 12,
                      color: selectedUsage != null
                          ? selectedUsage.color
                          : Colors.grey,
                      fontWeight: selectedUsage != null
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return GestureDetector(
                          onTapDown: (details) =>
                              _handleChartTap(details, size, usages.length),
                          child: CustomPaint(
                            size: size,
                            painter: _ModuleUsageChartPainter(
                              usages: usages,
                              selectedIndex: _selectedModuleIndex,
                              gridColor: Theme.of(context).dividerColor,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Rincian per Aplikasi',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...List.generate(usages.length, (index) {
            final item = usages[index];
            final isSelected = _selectedModuleIndex == index;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: isSelected ? item.color.withValues(alpha: 0.12) : null,
              child: ListTile(
                onTap: () => setState(() => _selectedModuleIndex = index),
                leading: CircleAvatar(
                  backgroundColor: item.color.withValues(alpha: 0.2),
                  child: Icon(Icons.apps, color: item.color),
                ),
                title: Text(
                  item.moduleName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('Total Sesi: ${item.totalSessions}'),
                trailing: Text(
                  '${item.activeUsers} User',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: item.color,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ModuleUsageChartPainter extends CustomPainter {
  final List<ModuleUserUsage> usages;
  final int? selectedIndex;
  final Color gridColor;

  _ModuleUsageChartPainter({
    required this.usages,
    required this.selectedIndex,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (usages.isEmpty) return;

    const bottomLabelHeight = 28.0;
    const topPadding = 14.0;
    final plotHeight = max(1.0, size.height - bottomLabelHeight - topPadding);
    final maxUsers = max(1, usages.map((e) => e.activeUsers).reduce(max));

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final y = topPadding + (plotHeight * (i / 3));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / usages.length;
    final barWidth = max(14.0, slotWidth * 0.48);

    for (int i = 0; i < usages.length; i++) {
      final item = usages[i];
      final ratio = (item.activeUsers / maxUsers).clamp(0.0, 1.0);
      final barHeight = ratio * plotHeight;
      final centerX = (i * slotWidth) + (slotWidth / 2);
      final left = centerX - (barWidth / 2);
      final top = topPadding + (plotHeight - barHeight);

      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );

      final paint = Paint()
        ..color = selectedIndex == i
            ? item.color
            : item.color.withValues(alpha: 0.75);

      canvas.drawRRect(rect, paint);

      final shortLabel = item.moduleName.split(' ').first;
      final tp = TextPainter(
        text: TextSpan(
          text: shortLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selectedIndex == i
                ? FontWeight.bold
                : FontWeight.normal,
            color: selectedIndex == i ? item.color : Colors.grey.shade700,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: max(24.0, slotWidth - 6));

      tp.paint(
        canvas,
        Offset(centerX - (tp.width / 2), size.height - bottomLabelHeight + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ModuleUsageChartPainter oldDelegate) {
    return oldDelegate.usages != usages ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.gridColor != gridColor;
  }
}
