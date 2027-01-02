import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:matrix_sphere/presentations/features/chats/widgets/contact_picker_sheet.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

/// Halaman detail toko & riwayat approval Matrix Sphere yang dibaca langsung
/// dari Firebase RTDB berdasarkan [shopId] (mis. `SHOP_MATRIX_01`).
class ShopIdApprovalDetailScreen extends StatefulWidget {
  final String shopId;
  final String? initialShopName;
  final String? initialOwnerUid;

  const ShopIdApprovalDetailScreen({
    super.key,
    required this.shopId,
    this.initialShopName,
    this.initialOwnerUid,
  });

  @override
  State<ShopIdApprovalDetailScreen> createState() =>
      _ShopIdApprovalDetailScreenState();
}

class _ShopIdApprovalDetailScreenState extends State<ShopIdApprovalDetailScreen> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _canApproveShops = false;
  String? _errorMessage;

  Set<int> _userDivisions = const <int>{};
  Map<String, dynamic>? _sellerMap;
  Map<String, dynamic>? _sphereShopMap;
  Map<String, dynamic>? _latestApprovalMap;
  Map<String, dynamic>? _ownerUserMap;
  Map<String, dynamic>? _approverUserMap;
  Map<String, dynamic>? _approverAccessMap;
  Map<String, dynamic>? _usersDirectory;
  Map<String, dynamic>? _salesAccountMap;
  List<Map<String, dynamic>> _approvalHistory = const <Map<String, dynamic>>[];
  int _productCount = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAllDetails());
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

  String get _resolvedShopName {
    final profileMap = _sellerMap?['company_profile'] is Map
        ? Map<String, dynamic>.from(_sellerMap!['company_profile'] as Map)
        : null;
    return _readNonEmpty(profileMap?['name']) ??
        _readNonEmpty(profileMap?['companyName']) ??
        _readNonEmpty(_sellerMap?['name']) ??
        _readNonEmpty(_sellerMap?['shopName']) ??
        _readNonEmpty(_sphereShopMap?['name']) ??
        _readNonEmpty(widget.initialShopName) ??
        'Toko ${widget.shopId}';
  }

  String? get _resolvedOwnerUid =>
      _readNonEmpty(_sellerMap?['ownerId']) ??
      _readNonEmpty(_sellerMap?['ownerUid']) ??
      _readNonEmpty(_sphereShopMap?['ownerUid']) ??
      _readNonEmpty(widget.initialOwnerUid);

  String? get _resolvedAdminUid => _readNonEmpty(_sellerMap?['adminUid']);

  String? get _resolvedSalesAccountId =>
      _readNonEmpty(_sellerMap?['salesAccountId']);

  String? get _resolvedVerifiedBy =>
      _readNonEmpty(_latestApprovalMap?['approvedByUid']) ??
      _readNonEmpty(_sellerMap?['verifiedBy']) ??
      _readNonEmpty(_sphereShopMap?['verifiedBy']);

  String? get _resolvedVerifiedAt =>
      _readNonEmpty(_latestApprovalMap?['approvedAt']) ??
      _readNonEmpty(_sellerMap?['verifiedAt']) ??
      _readNonEmpty(_sphereShopMap?['verifiedAt']);

  String? get _resolvedApprovalNote =>
      _readNonEmpty(_latestApprovalMap?['note']) ??
      _readNonEmpty(_sellerMap?['approvalNote']) ??
      _readNonEmpty(_sphereShopMap?['approvalNote']);

  ({String label, Color color, bool isPending, bool isApproved, bool isBanned})
      get _approvalBadge {
    const blockedStatuses = <String>{
      'rejected',
      'revoked',
      'suspended',
      'blocked',
      'inactive',
      'banned',
    };
    const approvedStatuses = <String>{'approved', 'verified', 'active'};

    final latestStatus = _readNonEmpty(_latestApprovalMap?['status'])
        ?.toLowerCase();
    final sellerStatus = _readNonEmpty(_sellerMap?['status'])?.toLowerCase();
    final sphereStatus = _readNonEmpty(_sphereShopMap?['status'])
        ?.toLowerCase();

    final isBanned =
        latestStatus == 'banned' ||
        sellerStatus == 'banned' ||
        sphereStatus == 'banned';

    final isExplicitPending =
        latestStatus == 'pending' ||
        (latestStatus == null &&
            (sellerStatus == 'pending' || sphereStatus == 'pending'));

    final isRejected =
        !isBanned &&
        ((latestStatus != null && blockedStatuses.contains(latestStatus)) ||
            (sellerStatus != null && blockedStatuses.contains(sellerStatus)) ||
            (sphereStatus != null && blockedStatuses.contains(sphereStatus)) ||
            (!isExplicitPending && _sellerMap?['active'] == false));

    final isApproved =
        !isBanned &&
        !isRejected &&
        ((latestStatus != null &&
                approvedStatuses.contains(latestStatus)) ||
            _latestApprovalMap?['approved'] == true ||
            _sellerMap?['verified'] == true ||
            _sphereShopMap?['verified'] == true);

    if (isBanned) {
      return (
        label: 'Banned',
        color: Colors.red.shade900,
        isPending: false,
        isApproved: false,
        isBanned: true,
      );
    }
    if (isRejected) {
      return (
        label: 'Ditolak',
        color: Colors.red,
        isPending: false,
        isApproved: false,
        isBanned: false,
      );
    }
    if (isApproved) {
      return (
        label: 'Disetujui',
        color: Colors.green,
        isPending: false,
        isApproved: true,
        isBanned: false,
      );
    }
    return (
      label: 'Pending',
      color: Colors.orange,
      isPending: true,
      isApproved: false,
      isBanned: false,
    );
  }

  List<String> get _workerUids {
    final workersRaw = _sphereShopMap?['workers'];
    if (workersRaw is! Map) return const <String>[];
    return workersRaw.entries
        .where((e) => e.value == true || (e.value is Map))
        .map((e) => e.key.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList()
      ..sort();
  }

  Future<void> _loadAllDetails() async {
    if (Firebase.apps.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Firebase belum terinisialisasi.';
      });
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final shopId = widget.shopId;
      final actorUid = FirebaseAuth.instance.currentUser?.uid;

      final baseResults = await Future.wait<Object?>([
        getUserDivisions(uid: actorUid),
        hasDivisionAccess(DivisionAccess.approval, uid: actorUid),
        _safeGetMap('shopId/$shopId'),
        _safeGetMap('approvals/shops/$shopId/latestApproval'),
        _safeGetMap('approvals/shops/$shopId/history'),
        _safeGetMap('products/$shopId'),
      ]);

      final divisions = baseResults[0] as Set<int>;
      final canApprove = baseResults[1] as bool;
      final sellerMap = baseResults[2] as Map<String, dynamic>?;
      final sphereMap = sellerMap;
      final latestApprovalMap = baseResults[3] as Map<String, dynamic>?;
      final historyRaw = baseResults[4] as Map<String, dynamic>?;
      final productsMap = baseResults[5] as Map<String, dynamic>?;

      final ownerUid =
          _readNonEmpty(sellerMap?['ownerId']) ??
          _readNonEmpty(sellerMap?['ownerUid']) ??
          _readNonEmpty(sphereMap?['ownerUid']) ??
          _readNonEmpty(widget.initialOwnerUid);
      final embeddedSalesAccount = sellerMap?['sales_accounts'] is Map
          ? Map<String, dynamic>.from(sellerMap!['sales_accounts'] as Map)
          : null;
      final approverUid =
          _readNonEmpty(latestApprovalMap?['approvedByUid']) ??
          _readNonEmpty(sellerMap?['verifiedBy']) ??
          _readNonEmpty(sphereMap?['verifiedBy']);

      final extraResults = await Future.wait<Map<String, dynamic>?>([
        ownerUid != null ? _safeGetMap('users/$ownerUid') : Future.value(null),
        approverUid != null
            ? _safeGetMap('users/$approverUid')
            : Future.value(null),
        approverUid != null
            ? _safeGetMap('uid_access/$approverUid')
            : Future.value(null),
        _safeGetMap('users'),
      ]);

      final historyList = <Map<String, dynamic>>[];
      if (historyRaw != null) {
        for (final entry in historyRaw.entries) {
          if (entry.value is Map) {
            final map = Map<String, dynamic>.from(entry.value as Map);
            map['_key'] = entry.key;
            historyList.add(map);
          }
        }
        historyList.sort((a, b) {
          final ta = int.tryParse('${a['approvedAt']}') ?? 0;
          final tb = int.tryParse('${b['approvedAt']}') ?? 0;
          return tb.compareTo(ta);
        });
      }

      if (!mounted) return;
      setState(() {
        _userDivisions = divisions;
        _canApproveShops = canApprove;
        _sellerMap = sellerMap;
        _sphereShopMap = sphereMap;
        _latestApprovalMap = latestApprovalMap;
        _ownerUserMap = extraResults[0];
        _salesAccountMap = embeddedSalesAccount;
        _approverUserMap = extraResults[1];
        _approverAccessMap = extraResults[2];
        _usersDirectory = extraResults[3];
        _approvalHistory = historyList;
        _productCount = productsMap?.length ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat detail toko: $e';
      });
    }
  }

  Future<void> _submitDecision(bool approved) async {
    if (_isSubmitting) return;

    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (actorUid.isEmpty) {
      _showSnack('Silakan login terlebih dahulu.');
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

    final noteCtrl = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approved ? 'Setujui Toko?' : 'Tolak Toko?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$_resolvedShopName (${widget.shopId})'),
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

    if (note == null || !mounted) return;

    setState(() => _isSubmitting = true);

    final nowIso = DateTime.now().toIso8601String();
    final approvalId = 'apr_${DateTime.now().millisecondsSinceEpoch}';
    final statusWord = approved ? 'approved' : 'rejected';
    final shopStatus = approved ? 'active' : 'rejected';
    final ownerUid = _resolvedOwnerUid;
    int succeededWrites = 0;

    try {
      try {
        await rtdbService.updateData('shopId/${widget.shopId}', {
          'verified': approved,
          'active': approved,
          'status': shopStatus,
          'verifiedAt': nowIso,
          'verifiedBy': actorUid,
          if (note.isNotEmpty) 'approvalNote': note,
        });
        succeededWrites++;
      } catch (_) {}

      if (_salesAccountMap != null || _resolvedSalesAccountId != null) {
        try {
          await rtdbService.updateData(
            'shopId/${widget.shopId}/sales_accounts',
            {
              if (_resolvedSalesAccountId != null)
                'accountId': _resolvedSalesAccountId,
              if (ownerUid != null && ownerUid.isNotEmpty) 'ownerUid': ownerUid,
              'status': shopStatus,
              'active': approved,
              'verified': approved,
              'canUploadVoucherSales': approved,
              'updatedAt': nowIso,
              if (ownerUid != null && ownerUid.isNotEmpty)
                'members/$ownerUid': {
                  'active': approved,
                  'verified': approved,
                  'canUploadVoucherSales': approved,
                },
            },
          );
        } catch (_) {}
      }

      final submittedByUid =
          _readNonEmpty(_latestApprovalMap?['submittedByUid']) ??
          ownerUid ??
          '';
      final submittedAt =
          _readNonEmpty(_latestApprovalMap?['submittedAt']) ??
          _readNonEmpty(_sellerMap?['createdAt']) ??
          nowIso;

      if (ownerUid != null && ownerUid.isNotEmpty) {
        try {
          await rtdbService.updateData('approvals/users/$ownerUid', {
            'shopId': widget.shopId,
            'ownerUid': ownerUid,
            if (submittedByUid.isNotEmpty) 'submittedByUid': submittedByUid,
            'submittedAt': submittedAt,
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
          await rtdbService.updateData('uid_access/$ownerUid', {
            'verified': approved,
            'updatedAt': nowIso,
            if (approved) ...{
              'primaryShopId': widget.shopId,
              'ownedShops/${widget.shopId}': true,
              'sellerShops/${widget.shopId}': true,
            },
          });
        } catch (_) {}
      }

      try {
        await rtdbService.setData(
          'approvals/shops/${widget.shopId}/history/$approvalId',
          {
            'shopId': widget.shopId,
            if (ownerUid != null && ownerUid.isNotEmpty) 'ownerUid': ownerUid,
            if (submittedByUid.isNotEmpty) 'submittedByUid': submittedByUid,
            'submittedAt': submittedAt,
            'approvedByUid': actorUid,
            'approvedAt': ServerValue.timestamp,
            'status': statusWord,
            if (note.isNotEmpty) 'note': note,
          },
        );
      } catch (_) {}

      try {
        await rtdbService.setData(
          'approvals/shops/${widget.shopId}/latestApproval',
          {
            'shopId': widget.shopId,
            if (ownerUid != null && ownerUid.isNotEmpty) 'ownerUid': ownerUid,
            if (submittedByUid.isNotEmpty) 'submittedByUid': submittedByUid,
            'submittedAt': submittedAt,
            'approvedByUid': actorUid,
            'approvedAt': nowIso,
            'status': statusWord,
            'approved': approved,
            'verified': approved,
            if (note.isNotEmpty) 'note': note,
          },
        );
      } catch (_) {}

      if (succeededWrites == 0) {
        throw StateError('Tidak ada path approval RTDB yang berhasil ditulis.');
      }

      await _loadAllDetails();
      if (!mounted) return;
      _showSnack(
        approved
            ? 'Toko "$_resolvedShopName" berhasil disetujui.'
            : 'Toko "$_resolvedShopName" ditolak / dinonaktifkan.',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal memperbarui status approval: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _copyValue(String label, String value) {
    unawaited(Clipboard.setData(ClipboardData(text: value)));
    _showSnack('$label disalin.');
  }

  String _formatUserLabel(String? uid, {Map<String, dynamic>? fallbackMap}) {
    final cleanUid = uid?.trim() ?? '';
    final map = fallbackMap ??
        (cleanUid.isNotEmpty && _usersDirectory?[cleanUid] is Map
            ? Map<String, dynamic>.from(_usersDirectory![cleanUid] as Map)
            : null);
    final name = _readNonEmpty(map?['displayName']) ?? _readNonEmpty(map?['name']);
    final username = _readNonEmpty(map?['username'])
        ?.replaceFirst(RegExp(r'^@+'), '');
    if (name != null && username != null) return '$name (@$username)';
    if (name != null) return name;
    if (username != null) return '@$username';
    return _readNonEmpty(map?['email']) ?? (cleanUid.isNotEmpty ? 'Pengguna' : '-');
  }

  void _startChat(String? peerUid, String peerLabel) {
    final target = peerUid?.trim() ?? '';
    final currentUser = FirebaseAuth.instance.currentUser;
    final myUid = currentUser?.uid.trim() ?? '';
    if (myUid.isEmpty || target.isEmpty || target == myUid) return;
    final myName = (currentUser?.displayName?.trim().isNotEmpty == true)
        ? currentUser!.displayName!.trim()
        : (currentUser?.email?.trim() ?? 'Pengguna');
    unawaited(
      openDirectChat(
        context,
        currentUserId: myUid,
        currentUserName: myName,
        peerId: target,
        peerName: peerLabel,
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  String _formatHistoryTime(Object? raw) {
    if (raw == null) return '-';
    final ms = int.tryParse('$raw');
    if (ms != null) {
      final dt = DateTime.fromMillisecondsSinceEpoch(ms);
      return dt.toLocal().toString().split('.').first;
    }
    return raw.toString();
  }

  @override
  Widget build(BuildContext context) {
    final badge = _approvalBadge;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final divListText = _userDivisions.isEmpty
        ? '-'
        : (_userDivisions.toList()..sort()).join(', ');

    final currentActorUid = FirebaseAuth.instance.currentUser?.uid.trim();
    final approverDivRaw = _approverAccessMap?['divisions'];
    final approverDivText = approverDivRaw is List && approverDivRaw.isNotEmpty
        ? (approverDivRaw
                  .map((e) => int.tryParse('$e'))
                  .whereType<int>()
                  .toList()
                ..sort())
              .join(', ')
        : '-';
    final approverName = _readNonEmpty(_approverUserMap?['displayName']);
    final approverUsername = _readNonEmpty(
      _approverUserMap?['username'],
    )?.replaceFirst(RegExp(r'^@+'), '');
    final approverEmail = _readNonEmpty(_approverUserMap?['email']);
    final approverDisplay = _formatUserLabel(
      _resolvedVerifiedBy,
      fallbackMap: _approverUserMap,
    );
    final ownerDisplay = _formatUserLabel(
      _resolvedOwnerUid,
      fallbackMap: _ownerUserMap,
    );
    final actorDisplay = _formatUserLabel(currentActorUid);
    final bannerUid =
        _readNonEmpty(_sellerMap?['bannedByUid']) ?? _resolvedVerifiedBy;
    final bannerDisplay = _formatUserLabel(bannerUid);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _resolvedShopName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang detail RTDB',
            onPressed: _isLoading ? null : _loadAllDetails,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAllDetails,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (_errorMessage != null)
                    Card(
                      color: scheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      ),
                    ),

                  // Header Status Toko
                  Card(
                    elevation: 0,
                    color: badge.color.withValues(alpha: 0.10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: badge.color.withValues(alpha: 0.45)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: badge.color.withValues(alpha: 0.18),
                            child: Icon(
                              Icons.storefront_rounded,
                              color: badge.color,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _resolvedShopName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ID: ${widget.shopId}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Chip(
                                  label: Text(
                                    badge.label,
                                    style: TextStyle(
                                      color: badge.color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  side: BorderSide(
                                    color: badge.color.withValues(alpha: 0.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Informasi Umum Toko
                  _SectionCard(
                    title: 'Informasi Toko',
                    icon: Icons.info_outline,
                    children: [
                      _InfoRow(
                        label: 'Shop ID',
                        value: widget.shopId,
                        onCopy: () => _copyValue('Shop ID', widget.shopId),
                      ),
                      _InfoRow(
                        label: 'Status Seller',
                        value:
                            _readNonEmpty(_sellerMap?['status']) ?? '-',
                      ),
                      _InfoRow(
                        label: 'Aktif / Verified',
                        value:
                            'active=${_sellerMap?['active'] ?? '-'} • verified=${_sellerMap?['verified'] ?? _sphereShopMap?['verified'] ?? '-'}',
                      ),
                      _InfoRow(
                        label: 'Jumlah Produk RTDB',
                        value: '$_productCount produk',
                      ),
                      if (_resolvedVerifiedBy != null)
                        _InfoRow(
                          label: 'Disetujui Oleh UID',
                          value: _resolvedVerifiedBy!,
                          onCopy: () =>
                              _copyValue('Verifier UID', _resolvedVerifiedBy!),
                        ),
                      if (_resolvedVerifiedAt != null)
                        _InfoRow(
                          label: 'Waktu Verifikasi',
                          value: _resolvedVerifiedAt!,
                        ),
                      if (_resolvedApprovalNote != null)
                        _InfoRow(
                          label: 'Catatan Approval',
                          value: _resolvedApprovalNote!,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Informasi Pemilik & Admin
                  _SectionCard(
                    title: 'Pemilik & Staf Toko',
                    icon: Icons.people_outline,
                    children: [
                      _InfoRow(
                        label: 'Pemilik Toko',
                        value: ownerDisplay,
                        onChat:
                            (_resolvedOwnerUid != null &&
                                _resolvedOwnerUid != currentActorUid)
                            ? () => _startChat(_resolvedOwnerUid, ownerDisplay)
                            : null,
                      ),
                      if (_ownerUserMap != null) ...[
                        if (_readNonEmpty(_ownerUserMap?['email']) != null)
                          _InfoRow(
                            label: 'Email Owner',
                            value: _readNonEmpty(_ownerUserMap?['email'])!,
                          ),
                        if (_readNonEmpty(_ownerUserMap?['role']) != null)
                          _InfoRow(
                            label: 'Role Owner',
                            value: _readNonEmpty(_ownerUserMap?['role'])!,
                          ),
                      ],
                      if (_resolvedAdminUid != null)
                        _InfoRow(
                          label: 'Admin Toko',
                          value: _formatUserLabel(_resolvedAdminUid),
                          onChat: _resolvedAdminUid != currentActorUid
                              ? () => _startChat(
                                    _resolvedAdminUid,
                                    _formatUserLabel(_resolvedAdminUid),
                                  )
                              : null,
                        ),
                      _InfoRow(
                        label: 'Pekerja',
                        value: _workerUids.isEmpty
                            ? '-'
                            : _workerUids.map(_formatUserLabel).join(', '),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Akun Sales / Voucher
                  if (_resolvedSalesAccountId != null ||
                      _salesAccountMap != null) ...[
                    _SectionCard(
                      title: 'Akun Sales & Voucher',
                      icon: Icons.point_of_sale_outlined,
                      children: [
                        _InfoRow(
                          label: 'Sales Account ID',
                          value: _resolvedSalesAccountId ?? '-',
                          onCopy: _resolvedSalesAccountId != null
                              ? () => _copyValue(
                                    'Sales Account ID',
                                    _resolvedSalesAccountId!,
                                  )
                              : null,
                        ),
                        if (_salesAccountMap != null) ...[
                          _InfoRow(
                            label: 'Status Sales',
                            value:
                                _readNonEmpty(_salesAccountMap?['status']) ??
                                '-',
                          ),
                          _InfoRow(
                            label: 'Upload Penjualan Voucher',
                            value:
                                _salesAccountMap?['canUploadVoucherSales'] ==
                                    true
                                ? 'Diizinkan'
                                : 'Tidak diizinkan',
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Informasi Approval oleh Matrix Sphere
                  _SectionCard(
                    title: 'Approval Matrix Sphere',
                    icon: Icons.how_to_reg_outlined,
                    children: [
                      _InfoRow(
                        label: 'Approver',
                        value: _resolvedVerifiedBy != null
                            ? approverDisplay
                            : 'Belum ada approval',
                        onChat:
                            (_resolvedVerifiedBy != null &&
                                _resolvedVerifiedBy != currentActorUid)
                            ? () => _startChat(
                                  _resolvedVerifiedBy,
                                  approverDisplay,
                                )
                            : null,
                      ),
                      if (approverUsername != null)
                        _InfoRow(
                          label: 'Username',
                          value: '@$approverUsername',
                        ),
                      if (approverEmail != null)
                        _InfoRow(
                          label: 'Email Approver',
                          value: approverEmail,
                        ),
                      if (_resolvedVerifiedBy != null)
                        _InfoRow(
                          label: 'Divisi Approver',
                          value: '[$approverDivText]',
                        ),
                      _InfoRow(
                        label: 'Waktu Approval',
                        value: _resolvedVerifiedAt ?? '-',
                      ),
                      if (_resolvedApprovalNote != null)
                        _InfoRow(
                          label: 'Catatan Approval',
                          value: _resolvedApprovalNote!,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Panel Keputusan Approval Divisi 9
                  _SectionCard(
                    title: 'Keputusan Approval (Divisi 9)',
                    icon: badge.isBanned
                        ? Icons.block_rounded
                        : badge.isApproved
                        ? Icons.verified_rounded
                        : _canApproveShops
                        ? Icons.verified_user
                        : Icons.lock_outline,
                    children: [
                      if (badge.isApproved) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.green.withValues(alpha: 0.40),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.green,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Toko Sudah Disetujui',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: Colors.green.shade800,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _InfoRow(
                                label: 'Disetujui Oleh',
                                value: _resolvedVerifiedBy != null
                                    ? approverDisplay
                                    : '-',
                                onChat:
                                    (_resolvedVerifiedBy != null &&
                                        _resolvedVerifiedBy != currentActorUid)
                                    ? () => _startChat(
                                          _resolvedVerifiedBy,
                                          approverDisplay,
                                        )
                                    : null,
                              ),
                              if (approverEmail != null)
                                _InfoRow(
                                  label: 'Email Approver',
                                  value: approverEmail,
                                ),
                              _InfoRow(
                                label: 'Waktu Approval',
                                value: _resolvedVerifiedAt ?? '-',
                              ),
                              if (_resolvedApprovalNote != null)
                                _InfoRow(
                                  label: 'Catatan',
                                  value: _resolvedApprovalNote!,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Jika seller melakukan pelanggaran, penanganan dilakukan melalui tab Pelanggaran (tindakan Banned oleh Divisi 8).',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ] else if (badge.isBanned) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.red.withValues(alpha: 0.40),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.block_rounded,
                                    color: Colors.red.shade800,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Toko Sedang Di-Banned',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: Colors.red.shade800,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _InfoRow(
                                label: 'Ditindak Oleh',
                                value: bannerUid != null ? bannerDisplay : '-',
                                onChat:
                                    (bannerUid != null &&
                                        bannerUid != currentActorUid)
                                    ? () => _startChat(bannerUid, bannerDisplay)
                                    : null,
                              ),
                              if (_readNonEmpty(_sellerMap?['banReason']) !=
                                  null)
                                _InfoRow(
                                  label: 'Alasan Banned',
                                  value: _readNonEmpty(
                                    _sellerMap?['banReason'],
                                  )!,
                                ),
                              if (_readNonEmpty(_sellerMap?['bannedAt']) !=
                                  null)
                                _InfoRow(
                                  label: 'Waktu Banned',
                                  value: _readNonEmpty(
                                    _sellerMap?['bannedAt'],
                                  )!,
                                ),
                            ],
                          ),
                        ),
                      ] else ...[
                        _InfoRow(
                          label: 'Akun Anda',
                          value: actorDisplay,
                        ),
                        Text(
                          _canApproveShops
                              ? 'Divisi Anda: [$divListText] • Anda berhak menyetujui atau menolak toko ini.'
                              : 'Mode lihat saja. Divisi Anda: [$divListText] • Memerlukan ${DivisionAccess.labelOf(DivisionAccess.approval)}.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _canApproveShops
                                ? Colors.green.shade700
                                : Colors.orange.shade800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: (_canApproveShops && !_isSubmitting)
                                    ? () => _submitDecision(false)
                                    : null,
                                icon: const Icon(Icons.close, size: 18),
                                label: const Text('Tolak'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: (_canApproveShops && !_isSubmitting)
                                    ? () => _submitDecision(true)
                                    : null,
                                icon: _isSubmitting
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
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Riwayat Approval
                  _SectionCard(
                    title: 'Riwayat Approval (${_approvalHistory.length})',
                    icon: Icons.history,
                    children: [
                      if (_approvalHistory.isEmpty)
                        const Text(
                          'Belum ada riwayat approval tercatat di approvals/shops.',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        )
                      else
                        ..._approvalHistory.map((h) {
                          final status =
                              (_readNonEmpty(h['status']) ?? '-').toUpperCase();
                          final note = _readNonEmpty(h['note']);
                          final by = _readNonEmpty(h['approvedByUid']) ?? '-';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      status,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _formatHistoryTime(h['approvedAt']),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Approver: ${by == '-' ? '-' : _formatUserLabel(by)}'
                                        '${by == _resolvedVerifiedBy && approverName != null && !approverDisplay.contains(approverName) ? ' ($approverName)' : ''}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    if (by != '-' && by != currentActorUid)
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        tooltip: 'Chat Approver',
                                        icon: Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                          color: scheme.primary,
                                        ),
                                        onPressed: () => _startChat(
                                          by,
                                          _formatUserLabel(by),
                                        ),
                                      ),
                                  ],
                                ),
                                if (note != null)
                                  Text(
                                    'Catatan: $note',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                const Divider(height: 12),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const Divider(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onCopy;
  final VoidCallback? onChat;

  const _InfoRow({
    required this.label,
    required this.value,
    this.onCopy,
    this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
          if (onChat != null)
            InkWell(
              onTap: onChat,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          if (onCopy != null)
            InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.copy_outlined, size: 16),
              ),
            ),
        ],
      ),
    );
  }
}
