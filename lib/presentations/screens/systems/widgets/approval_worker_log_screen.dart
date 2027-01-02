import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:matrix_sphere/presentations/features/chats/widgets/contact_picker_sheet.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';

import 'shop_id_approval_detail_screen.dart';

/// Satu catatan keputusan approval toko oleh pekerja Matrix.
class ApprovalLogEntry {
  final String id;
  final String shopId;
  final String shopName;
  final String approverUid;
  final String approverName;
  final String? approverUsername;
  final String? approverEmail;
  final String? approverPhotoUrl;
  final List<int> approverDivisions;
  final String status; // approved | rejected | banned | pending
  final int timestampMs;
  final String? note;

  const ApprovalLogEntry({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.approverUid,
    required this.approverName,
    this.approverUsername,
    this.approverEmail,
    this.approverPhotoUrl,
    this.approverDivisions = const <int>[],
    required this.status,
    required this.timestampMs,
    this.note,
  });

  String get approverHandle {
    if (approverUsername != null && approverUsername!.isNotEmpty) {
      return '@$approverUsername';
    }
    if (approverEmail != null && approverEmail!.isNotEmpty) {
      return approverEmail!;
    }
    return approverName;
  }

  bool get isApproved =>
      status == 'approved' || status == 'verified' || status == 'active';
  bool get isRejected =>
      status == 'rejected' ||
      status == 'revoked' ||
      status == 'suspended' ||
      status == 'banned';
}

/// Ringkasan daftar pekerja Matrix yang melakukan keputusan approval.
class _ApproverSummary {
  final String uid;
  final String name;
  final String? username;
  final String? email;
  final String? photoUrl;
  final List<int> divisions;
  final int totalCount;
  final int approvedCount;
  final int rejectedCount;
  final int lastTimestampMs;
  final List<ApprovalLogEntry> entries;

  const _ApproverSummary({
    required this.uid,
    required this.name,
    this.username,
    this.email,
    this.photoUrl,
    required this.divisions,
    required this.totalCount,
    required this.approvedCount,
    required this.rejectedCount,
    required this.lastTimestampMs,
    required this.entries,
  });

  String get handle {
    if (username != null && username!.isNotEmpty) return '@$username';
    if (email != null && email!.isNotEmpty) return email!;
    return name;
  }
}

enum _LogViewMode { workers, timeline }

/// Halaman Log Approval Pekerja Matrix: menampilkan daftar pekerja Matrix
/// yang melakukan approval toko beserta UID, jumlah keputusan, dan riwayat
/// lengkap tiap toko (`approvals/shops`).
class ApprovalWorkerLogScreen extends StatefulWidget {
  const ApprovalWorkerLogScreen({super.key});

  @override
  State<ApprovalWorkerLogScreen> createState() =>
      _ApprovalWorkerLogScreenState();
}

class _ApprovalWorkerLogScreenState extends State<ApprovalWorkerLogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  _LogViewMode _viewMode = _LogViewMode.workers;
  String _statusFilter = 'Semua'; // Semua | Disetujui | Ditolak
  String _searchQuery = '';

  List<ApprovalLogEntry> _entries = const <ApprovalLogEntry>[];
  List<_ApproverSummary> _workers = const <_ApproverSummary>[];
  String? _selectedWorkerUid;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLogs());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadLogs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<Map<String, dynamic>?>([
        _safeGetMap('approvals/shops'),
        _safeGetMap('shopId'),
        _safeGetMap('users'),
        _safeGetMap('uid_access'),
      ]);

      final approvalsRoot = results[0] ?? const <String, dynamic>{};
      final shopsRoot = results[1] ?? const <String, dynamic>{};
      final usersRoot = results[2] ?? const <String, dynamic>{};
      final accessRoot = results[3] ?? const <String, dynamic>{};

      final parsed = <ApprovalLogEntry>[];
      final seenIds = <String>{};

      String resolveShopName(String shopId) {
        final shopMap = SafeParse.asStringMap(shopsRoot[shopId]);
        final profile = SafeParse.asStringMap(shopMap['company_profile']);
        return SafeParse.asString(
          profile['name'] ??
              profile['companyName'] ??
              shopMap['name'] ??
              shopMap['shopName'],
          fallback: 'Toko $shopId',
        );
      }

      ApprovalLogEntry buildEntry({
        required String id,
        required String shopId,
        required Map<String, dynamic> map,
      }) {
        final approverUid = SafeParse.asString(
          map['approvedByUid'] ?? map['verifiedBy'],
        );
        final userMap = SafeParse.asStringMap(usersRoot[approverUid]);
        final accessMap = SafeParse.asStringMap(accessRoot[approverUid]);
        final divisions = parseDivisionIds(accessMap['divisions']).toList()
          ..sort();

        final username = SafeParse.asString(
          userMap['username'],
        ).replaceFirst(RegExp(r'^@+'), '');
        final displayName = SafeParse.asString(
          userMap['displayName'] ??
              userMap['name'] ??
              (username.isNotEmpty ? username : null),
          fallback: 'Pekerja Matrix',
        );
        final email = SafeParse.asString(userMap['email']);
        final photoUrl = SafeParse.asString(
          userMap['photoUrl'] ?? userMap['photoURL'],
        );

        final status = SafeParse.asString(
          map['status'],
          fallback: map['approved'] == true ? 'approved' : 'pending',
        ).toLowerCase();

        final timestampMs =
            SafeParse.asTimestampMs(
              map['approvedAt'] ?? map['verifiedAt'] ?? map['updatedAt'],
            ) ??
            0;

        return ApprovalLogEntry(
          id: id,
          shopId: shopId,
          shopName: resolveShopName(shopId),
          approverUid: approverUid,
          approverName: displayName,
          approverUsername: username.isNotEmpty ? username : null,
          approverEmail: email.isNotEmpty ? email : null,
          approverPhotoUrl: photoUrl.isNotEmpty ? photoUrl : null,
          approverDivisions: divisions,
          status: status,
          timestampMs: timestampMs,
          note: SafeParse.asString(map['note']).isNotEmpty
              ? SafeParse.asString(map['note'])
              : null,
        );
      }

      approvalsRoot.forEach((shopId, wrapperRaw) {
        final wrapper = SafeParse.asStringMap(wrapperRaw);
        final history = SafeParse.asStringMap(wrapper['history']);
        var addedHistory = false;

        history.forEach((approvalId, entryRaw) {
          final map = SafeParse.asStringMap(entryRaw);
          if (map.isEmpty) return;
          final approverUid = SafeParse.asString(
            map['approvedByUid'] ?? map['verifiedBy'],
          );
          if (approverUid.isEmpty) return;

          final key = '$shopId::$approvalId';
          if (seenIds.add(key)) {
            parsed.add(buildEntry(id: approvalId, shopId: shopId, map: map));
            addedHistory = true;
          }
        });

        if (!addedHistory) {
          final latest = SafeParse.asStringMap(wrapper['latestApproval']);
          final approverUid = SafeParse.asString(
            latest['approvedByUid'] ?? latest['verifiedBy'],
          );
          if (latest.isNotEmpty && approverUid.isNotEmpty) {
            final key = '$shopId::latest';
            if (seenIds.add(key)) {
              parsed.add(buildEntry(id: 'latest', shopId: shopId, map: latest));
            }
          }
        }
      });

      // Fallback dari node shopId/$shopId apabila approvals/shops belum lengkap.
      shopsRoot.forEach((shopId, raw) {
        final shopMap = SafeParse.asStringMap(raw);
        final verifierUid = SafeParse.asString(shopMap['verifiedBy']);
        if (verifierUid.isEmpty) return;
        final alreadyHasShop = parsed.any((e) => e.shopId == shopId);
        if (alreadyHasShop) return;
        parsed.add(
          buildEntry(
            id: 'shop_verified',
            shopId: shopId,
            map: <String, dynamic>{
              'approvedByUid': verifierUid,
              'approvedAt': shopMap['verifiedAt'],
              'status': shopMap['status'] ??
                  (shopMap['verified'] == true ? 'approved' : 'pending'),
              'approved': shopMap['verified'] == true,
              'note': shopMap['approvalNote'],
            },
          ),
        );
      });

      parsed.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));

      final grouped = <String, List<ApprovalLogEntry>>{};
      for (final entry in parsed) {
        if (entry.approverUid.isEmpty) continue;
        grouped.putIfAbsent(entry.approverUid, () => <ApprovalLogEntry>[]).add(
          entry,
        );
      }

      final workers = grouped.entries.map((group) {
        final list = group.value;
        final first = list.first;
        final approvedCount = list.where((e) => e.isApproved).length;
        final rejectedCount = list.where((e) => e.isRejected).length;
        return _ApproverSummary(
          uid: group.key,
          name: first.approverName,
          username: first.approverUsername,
          email: first.approverEmail,
          photoUrl: first.approverPhotoUrl,
          divisions: first.approverDivisions,
          totalCount: list.length,
          approvedCount: approvedCount,
          rejectedCount: rejectedCount,
          lastTimestampMs: list.first.timestampMs,
          entries: list,
        );
      }).toList()
        ..sort((a, b) {
          final countCmp = b.totalCount.compareTo(a.totalCount);
          return countCmp != 0
              ? countCmp
              : b.lastTimestampMs.compareTo(a.lastTimestampMs);
        });

      if (!mounted) return;
      setState(() {
        _entries = parsed;
        _workers = workers;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = FirebaseErrorMapper.toMessage(
          e,
          fallback: 'Gagal memuat log approval pekerja Matrix.',
        );
      });
    }
  }

  String _formatTime(int ms) {
    final dt = DateFormatter.fromTimestampMs(ms);
    if (dt == null) return '-';
    return DateFormatter.formatDateTime(dt);
  }

  Color _statusColor(ApprovalLogEntry entry) {
    if (entry.status == 'banned') return Colors.red.shade900;
    if (entry.isApproved) return Colors.green;
    if (entry.isRejected) return Colors.red;
    return Colors.orange;
  }

  String _statusLabel(ApprovalLogEntry entry) {
    if (entry.status == 'banned') return 'Banned';
    if (entry.isApproved) return 'Disetujui';
    if (entry.isRejected) return 'Ditolak';
    return 'Pending';
  }

  bool _matchesStatus(ApprovalLogEntry entry) {
    switch (_statusFilter) {
      case 'Disetujui':
        return entry.isApproved;
      case 'Ditolak':
        return entry.isRejected;
      default:
        return true;
    }
  }

  List<ApprovalLogEntry> get _filteredTimeline {
    final q = _searchQuery.trim().toLowerCase();
    return _entries.where((e) {
      if (!_matchesStatus(e)) return false;
      if (_selectedWorkerUid != null && e.approverUid != _selectedWorkerUid) {
        return false;
      }
      if (q.isEmpty) return true;
      return e.approverName.toLowerCase().contains(q) ||
          (e.approverUsername ?? '').toLowerCase().contains(q) ||
          e.approverUid.toLowerCase().contains(q) ||
          (e.approverEmail ?? '').toLowerCase().contains(q) ||
          e.shopName.toLowerCase().contains(q) ||
          e.shopId.toLowerCase().contains(q);
    }).toList();
  }

  List<_ApproverSummary> get _filteredWorkers {
    final q = _searchQuery.trim().toLowerCase();
    return _workers.where((w) {
      if (_statusFilter == 'Disetujui' && w.approvedCount == 0) return false;
      if (_statusFilter == 'Ditolak' && w.rejectedCount == 0) return false;
      if (q.isEmpty) return true;
      return w.name.toLowerCase().contains(q) ||
          (w.username ?? '').toLowerCase().contains(q) ||
          w.uid.toLowerCase().contains(q) ||
          (w.email ?? '').toLowerCase().contains(q) ||
          w.entries.any(
            (e) =>
                e.shopName.toLowerCase().contains(q) ||
                e.shopId.toLowerCase().contains(q),
          );
    }).toList();
  }

  void _startChat(String peerUid, String peerName) {
    final user = FirebaseAuth.instance.currentUser;
    final myUid = user?.uid.trim() ?? '';
    if (myUid.isEmpty || peerUid.isEmpty || peerUid == myUid) return;
    final myName = (user?.displayName?.trim().isNotEmpty == true)
        ? user!.displayName!.trim()
        : (user?.email?.trim() ?? 'Pengguna');
    unawaited(
      openDirectChat(
        context,
        currentUserId: myUid,
        currentUserName: myName,
        peerId: peerUid,
        peerName: peerName,
      ),
    );
  }

  Future<void> _openShopDetail(ApprovalLogEntry entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ShopIdApprovalDetailScreen(
          shopId: entry.shopId,
          initialShopName: entry.shopName,
        ),
      ),
    );
    if (mounted) unawaited(_loadLogs());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final totalApproved = _entries.where((e) => e.isApproved).length;
    final totalRejected = _entries.where((e) => e.isRejected).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Approval Pekerja Matrix'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang log',
            onPressed: _isLoading ? null : _loadLogs,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadLogs,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                children: [
                  if (_errorMessage != null)
                    Card(
                      color: scheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      ),
                    ),

                  // Ringkasan cepat
                  Row(
                    children: [
                      _MetricPill(
                        label: 'Pekerja',
                        value: '${_workers.length}',
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      _MetricPill(
                        label: 'Disetujui',
                        value: '$totalApproved',
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _MetricPill(
                        label: 'Ditolak',
                        value: '$totalRejected',
                        color: Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Pencarian
                  TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: 'Cari nama pekerja, @username, nama toko / shopId...',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.clear_rounded),
                            ),
                    ),
                    onChanged: (value) => setState(() => _searchQuery = value),
                  ),
                  const SizedBox(height: 10),

                  // Mode tampilan & filter status
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        avatar: const Icon(Icons.badge_outlined, size: 16),
                        label: const Text('Daftar Pekerja'),
                        selected: _viewMode == _LogViewMode.workers,
                        onSelected: (_) => setState(() {
                          _viewMode = _LogViewMode.workers;
                          _selectedWorkerUid = null;
                        }),
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.history_rounded, size: 16),
                        label: const Text('Semua Log'),
                        selected: _viewMode == _LogViewMode.timeline,
                        onSelected: (_) =>
                            setState(() => _viewMode = _LogViewMode.timeline),
                      ),
                      const SizedBox(width: 4),
                      for (final label in const ['Semua', 'Disetujui', 'Ditolak'])
                        FilterChip(
                          label: Text(label),
                          selected: _statusFilter == label,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) =>
                              setState(() => _statusFilter = label),
                        ),
                    ],
                  ),
                  if (_selectedWorkerUid != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        label: Text(
                          'Filter: ${_workers.where((w) => w.uid == _selectedWorkerUid).map((w) => w.name).firstOrNull ?? _selectedWorkerUid}',
                        ),
                        onDeleted: () =>
                            setState(() => _selectedWorkerUid = null),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  if (_viewMode == _LogViewMode.workers)
                    ..._buildWorkerCards(context)
                  else
                    ..._buildTimelineCards(context),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildWorkerCards(BuildContext context) {
    final workers = _filteredWorkers;
    if (workers.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Text('Belum ada pekerja Matrix yang tercatat melakukan approval.'),
          ),
        ),
      ];
    }

    final scheme = Theme.of(context).colorScheme;
    return workers.map((worker) {
      final hasDiv9 = worker.divisions.contains(DivisionAccess.approval);
      final divText = worker.divisions.isEmpty
          ? '-'
          : worker.divisions.join(', ');

      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          leading: CircleAvatar(
            backgroundColor: hasDiv9
                ? Colors.green.withValues(alpha: 0.16)
                : scheme.primaryContainer,
            backgroundImage: worker.photoUrl != null
                ? NetworkImage(worker.photoUrl!)
                : null,
            child: worker.photoUrl != null
                ? null
                : Text(
                    StringHelper.initials(worker.name),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: hasDiv9
                          ? Colors.green.shade800
                          : scheme.onPrimaryContainer,
                    ),
                  ),
          ),
          title: Text(
            worker.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      worker.handle,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (worker.uid !=
                      FirebaseAuth.instance.currentUser?.uid.trim())
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Chat ${worker.name}',
                      icon: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                      onPressed: () => _startChat(worker.uid, worker.name),
                    ),
                ],
              ),
              if (worker.email != null && worker.username != null)
                Text(
                  worker.email!,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _TinyTag(
                    label: 'Divisi [$divText]',
                    color: hasDiv9 ? Colors.green : scheme.primary,
                  ),
                  _TinyTag(
                    label: '${worker.approvedCount} disetujui',
                    color: Colors.green,
                  ),
                  if (worker.rejectedCount > 0)
                    _TinyTag(
                      label: '${worker.rejectedCount} ditolak',
                      color: Colors.red,
                    ),
                ],
              ),
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${worker.totalCount}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Text('aksi', style: TextStyle(fontSize: 10)),
            ],
          ),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 8),
            ...worker.entries.where(_matchesStatus).map((entry) {
              final color = _statusColor(entry);
              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: Icon(
                  entry.isApproved
                      ? Icons.check_circle_outline_rounded
                      : Icons.cancel_outlined,
                  color: color,
                  size: 20,
                ),
                title: Text(
                  '${entry.shopName} (${entry.shopId})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  '${_formatTime(entry.timestampMs)}'
                  '${entry.note != null ? ' • ${entry.note}' : ''}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: Text(
                  _statusLabel(entry),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
                onTap: () => unawaited(_openShopDetail(entry)),
              );
            }),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildTimelineCards(BuildContext context) {
    final entries = _filteredTimeline;
    if (entries.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Text('Tidak ada log approval yang sesuai filter.'),
          ),
        ),
      ];
    }

    final scheme = Theme.of(context).colorScheme;
    return entries.map((entry) {
      final color = _statusColor(entry);
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => unawaited(_openShopDetail(entry)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _TinyTag(label: _statusLabel(entry), color: color),
                    const Spacer(),
                    Text(
                      _formatTime(entry.timestampMs),
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${entry.shopName} (${entry.shopId})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Approver: ${entry.approverName}'
                        '${entry.approverUsername != null ? ' (@${entry.approverUsername})' : ''}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    if (entry.approverUid !=
                        FirebaseAuth.instance.currentUser?.uid.trim())
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () =>
                            _startChat(entry.approverUid, entry.approverName),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 14,
                        ),
                        label: const Text(
                          'Chat',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                  ],
                ),
                if (entry.note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan: ${entry.note}',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TinyTag extends StatelessWidget {
  final String label;
  final Color color;

  const _TinyTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
