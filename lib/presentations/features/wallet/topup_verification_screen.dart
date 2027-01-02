import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:matrix_sphere/presentations/features/chats/widgets/contact_picker_sheet.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'data/wallet_data.dart';

class _TopupQueueItem {
  final String requestId;
  final String uid;
  final String userName;
  final String? userUsername;
  final String? userEmail;
  final int amount;
  final int adminFee;
  final String methodLabel;
  final String status;
  final String? note;
  final String? proofUrl;
  final String? processedByUid;
  final String? processedByLabel;
  final String? processNote;
  final int createdAtMs;

  const _TopupQueueItem({
    required this.requestId,
    required this.uid,
    required this.userName,
    this.userUsername,
    this.userEmail,
    required this.amount,
    required this.adminFee,
    required this.methodLabel,
    required this.status,
    this.note,
    this.proofUrl,
    this.processedByUid,
    this.processedByLabel,
    this.processNote,
    required this.createdAtMs,
  });

  bool get isPending => status == 'pending';
  String get userHandle => (userUsername != null && userUsername!.isNotEmpty)
      ? '@$userUsername'
      : (userEmail ?? userName);
}

/// Layar antrean verifikasi **Top Up Transfer Bank** untuk Divisi Keuangan
/// (Divisi 10 `financeVerify` & Divisi 11 `financeManage`).
///
/// Saat disetujui:
/// 1. `wallets/$uid/topup_requests/$requestId` -> `status: 'approved'`
/// 2. `wallets/$uid/balance` += `amount` (`ServerValue.increment`)
/// 3. `wallets/$uid/transactions/topup_$requestId` (**Logger User**)
/// 4. `matrix_cashflow/topup_$requestId` (**Logger Matrix**)
/// 5. `notifications/$uid/topup_$requestId` (notifikasi ke user)
class TopupVerificationScreen extends StatefulWidget {
  const TopupVerificationScreen({super.key});

  @override
  State<TopupVerificationScreen> createState() =>
      _TopupVerificationScreenState();
}

class _TopupVerificationScreenState extends State<TopupVerificationScreen> {
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  bool _isLoading = true;
  bool _canProcess = false;
  String? _busyRequestId;
  String? _errorMessage;
  String _filter = 'pending'; // pending | approved | rejected | all
  List<_TopupQueueItem> _items = const <_TopupQueueItem>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadQueue());
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  String _formatUser(
    String uid,
    Map<String, dynamic> usersRoot, {
    String fallback = 'Pengguna',
  }) {
    final map = SafeParse.asStringMap(usersRoot[uid]);
    final name = SafeParse.asString(map['displayName'] ?? map['name']);
    final username = SafeParse.asString(
      map['username'],
    ).replaceFirst(RegExp(r'^@+'), '');
    if (name.isNotEmpty && username.isNotEmpty) return '$name (@$username)';
    if (name.isNotEmpty) return name;
    if (username.isNotEmpty) return '@$username';
    final email = SafeParse.asString(map['email']);
    return email.isNotEmpty ? email : fallback;
  }

  Future<void> _loadQueue() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final actorUid = FirebaseAuth.instance.currentUser?.uid;
      final accessChecks = await Future.wait<bool>([
        hasDivisionAccess(DivisionAccess.financeVerify, uid: actorUid),
        hasDivisionAccess(DivisionAccess.financeManage, uid: actorUid),
      ]);
      final canProcess = accessChecks.any((ok) => ok);

      final fetched = await Future.wait<Map<String, dynamic>?>([
        _safeGetMap('wallets'),
        _safeGetMap('users'),
        _safeGetMap('finance_notifications'),
      ]);

      final walletsRoot = fetched[0] ?? const <String, dynamic>{};
      final usersRoot = fetched[1] ?? const <String, dynamic>{};
      final financeAlertsRoot = fetched[2] ?? const <String, dynamic>{};
      final parsed = <_TopupQueueItem>[];

      walletsRoot.forEach((uid, walletRaw) {
        final walletMap = SafeParse.asStringMap(walletRaw);
        final requests = SafeParse.asStringMap(walletMap['topup_requests']);
        if (requests.isEmpty) return;

        final userMap = SafeParse.asStringMap(usersRoot[uid]);
        final username = SafeParse.asString(
          userMap['username'],
        ).replaceFirst(RegExp(r'^@+'), '');
        final name = SafeParse.asString(
          userMap['displayName'] ?? userMap['name'],
          fallback: username.isNotEmpty ? '@$username' : 'Pengguna',
        );
        final email = SafeParse.asString(userMap['email']);

        requests.forEach((requestId, reqRaw) {
          final req = SafeParse.asStringMap(reqRaw);
          if (req.isEmpty) return;
          final processedByUid = SafeParse.asString(req['processedByUid']);
          final proofUrl = SafeParse.asString(
            req['proofUrl'] ?? req['receiptUrl'],
          );
          final methodKey = SafeParse.asString(req['method']);
          final methodLabel = SafeParse.asString(
            req['methodLabel'],
            fallback: WalletPaymentMethod.fromKey(methodKey).label,
          );

          parsed.add(
            _TopupQueueItem(
              requestId: requestId,
              uid: uid,
              userName: name,
              userUsername: username.isNotEmpty ? username : null,
              userEmail: email.isNotEmpty ? email : null,
              amount: SafeParse.asInt(req['amount']),
              adminFee: SafeParse.asInt(req['adminFee']),
              methodLabel: methodLabel,
              status: SafeParse.asString(
                req['status'],
                fallback: 'pending',
              ).toLowerCase(),
              note: SafeParse.asString(req['note']).isNotEmpty
                  ? SafeParse.asString(req['note'])
                  : null,
              proofUrl: proofUrl.isNotEmpty ? proofUrl : null,
              processedByUid: processedByUid.isNotEmpty
                  ? processedByUid
                  : null,
              processedByLabel: processedByUid.isNotEmpty
                  ? _formatUser(
                      processedByUid,
                      usersRoot,
                      fallback: 'Tim Keuangan',
                    )
                  : null,
              processNote: SafeParse.asString(
                req['rejectReason'] ?? req['processNote'],
              ).isNotEmpty
                  ? SafeParse.asString(
                      req['rejectReason'] ?? req['processNote'],
                    )
                  : null,
              createdAtMs: SafeParse.asTimestampMs(req['createdAt']) ?? 0,
            ),
          );
        });
      });

      // Fallback read-only untuk pekerja biasa (non-keuangan) yang tidak
      // memiliki izin baca root `wallets`, dari `finance_notifications`.
      if (parsed.isEmpty && financeAlertsRoot.isNotEmpty) {
        financeAlertsRoot.forEach((key, raw) {
          final alert = SafeParse.asStringMap(raw);
          if (alert.isEmpty) return;
          final uid = SafeParse.asString(alert['uid']);
          final requestId = SafeParse.asString(
            alert['requestId'],
            fallback: key,
          );
          final userMap = SafeParse.asStringMap(usersRoot[uid]);
          final username = SafeParse.asString(
            userMap['username'],
          ).replaceFirst(RegExp(r'^@+'), '');
          final name = SafeParse.asString(
            alert['actorName'] ?? userMap['displayName'] ?? userMap['name'],
            fallback: username.isNotEmpty ? '@$username' : 'Pengguna',
          );
          final proofUrl = SafeParse.asString(alert['proofUrl']);
          parsed.add(
            _TopupQueueItem(
              requestId: requestId,
              uid: uid,
              userName: name,
              userUsername: username.isNotEmpty ? username : null,
              userEmail: SafeParse.asString(userMap['email']).isNotEmpty
                  ? SafeParse.asString(userMap['email'])
                  : null,
              amount: SafeParse.asInt(alert['amount']),
              adminFee: 0,
              methodLabel: 'Transfer Bank',
              status: SafeParse.asString(
                alert['status'],
                fallback: 'pending',
              ).toLowerCase(),
              proofUrl: proofUrl.isNotEmpty ? proofUrl : null,
              createdAtMs: SafeParse.asTimestampMs(alert['createdAt']) ?? 0,
            ),
          );
        });
      }

      parsed.sort((a, b) {
        if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
        return b.createdAtMs.compareTo(a.createdAtMs);
      });

      if (!mounted) return;
      setState(() {
        _canProcess = canProcess;
        _items = parsed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = FirebaseErrorMapper.toMessage(
          e,
          fallback: 'Gagal memuat antrean verifikasi top up.',
        );
      });
    }
  }

  Future<void> _processRequest(_TopupQueueItem item, bool approve) async {
    if (_busyRequestId != null) return;
    final actorUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (actorUid.isEmpty) {
      showCenterSnackBar(
        context,
        'Silakan login terlebih dahulu.',
        isError: true,
      );
      return;
    }

    final checks = await Future.wait<bool>([
      hasDivisionAccess(DivisionAccess.financeVerify, uid: actorUid),
      hasDivisionAccess(DivisionAccess.financeManage, uid: actorUid),
    ]);
    final allowed = checks.any((ok) => ok);
    if (!mounted) return;
    setState(() => _canProcess = allowed);

    if (!allowed) {
      showCenterSnackBar(
        context,
        'Akses ditolak: hanya Divisi 10 / 11 (Keuangan) yang dapat '
        'memverifikasi & mengeksekusi top up.',
        isError: true,
      );
      return;
    }

    final noteCtrl = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Setujui Top Up?' : 'Tolak Top Up?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengguna: ${item.userName} (${item.userHandle})\n'
              'Nominal: ${CurrencyFormatter.formatRupiah(item.amount)}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: approve
                    ? 'Catatan verifikasi (opsional)'
                    : 'Alasan penolakan (wajib)',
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
            style: approve
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                  ),
            onPressed: () {
              final text = noteCtrl.text.trim();
              if (!approve && text.isEmpty) {
                showCenterSnackBar(
                  ctx,
                  'Mohon isi alasan penolakan.',
                  isError: true,
                );
                return;
              }
              Navigator.of(ctx).pop(text);
            },
            child: Text(approve ? 'Setujui & Tambah Saldo' : 'Tolak'),
          ),
        ],
      ),
    );
    noteCtrl.dispose();
    if (note == null || !mounted) return;

    setState(() => _busyRequestId = item.requestId);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final statusWord = approve ? 'approved' : 'rejected';

    try {
      // 1. Update status pengajuan top up
      await _db.ref('wallets/${item.uid}/topup_requests/${item.requestId}').update({
        'status': statusWord,
        'processedByUid': actorUid,
        'processedAt': nowMs,
        if (approve && note.isNotEmpty) 'processNote': note,
        if (!approve) 'rejectReason': note,
      });

      if (approve) {
        // 2. Tambah saldo user secara atomik
        await _db.ref('wallets/${item.uid}').update({
          'balance': ServerValue.increment(item.amount),
          'currency': 'IDR',
          'updatedAt': nowMs,
        });

        // 3. Catat ke Logger User (`wallets/$uid/transactions`)
        await _db
            .ref('wallets/${item.uid}/transactions/topup_${item.requestId}')
            .set({
              'type': 'topup',
              'amount': item.amount,
              'status': 'completed',
              'description': 'Top Up Saldo • ${item.methodLabel}',
              'methodLabel': item.methodLabel,
              'requestId': item.requestId,
              if (item.proofUrl != null) 'proofUrl': item.proofUrl,
              'processedByUid': actorUid,
              if (note.isNotEmpty) 'processNote': note,
              'createdAt': nowMs,
            });
      }

      // 4. Catat ke Logger Matrix (`matrix_cashflow`)
      await _db.ref('matrix_cashflow/topup_${item.requestId}').set({
        'type': 'topup_verification',
        'status': statusWord,
        'uid': item.uid,
        'userName': item.userName,
        'requestId': item.requestId,
        'amount': approve ? item.amount : 0,
        'nominal': item.amount,
        'methodLabel': item.methodLabel,
        if (item.proofUrl != null) 'proofUrl': item.proofUrl,
        'processedByUid': actorUid,
        if (note.isNotEmpty) 'note': note,
        'createdAt': nowMs,
      });

      // 5. Kirim notifikasi hasil verifikasi ke user
      try {
        await _db.ref('notifications/${item.uid}/topup_${item.requestId}').set({
          'title': approve ? 'Top Up Disetujui' : 'Top Up Ditolak',
          'body': approve
              ? 'Saldo sebesar ${CurrencyFormatter.formatRupiah(item.amount)} telah ditambahkan ke wallet Anda.'
              : 'Pengajuan top up ${CurrencyFormatter.formatRupiah(item.amount)} ditolak. Alasan: $note',
          'category': 'system',
          'module': 'Wallet',
          'severity': approve ? 'info' : 'warning',
          'isRead': false,
          'createdAt': nowMs,
        });
      } catch (_) {}

      // 6. Tandai notifikasi antrean Divisi Keuangan sudah dibaca/diproses
      try {
        await _db.ref('finance_notifications/topup_${item.requestId}').update({
          'isRead': true,
          'readAt': ServerValue.timestamp,
          'status': statusWord,
        });
      } catch (_) {}

      if (!mounted) return;
      showCenterSnackBar(
        context,
        approve
            ? 'Top up ${CurrencyFormatter.formatRupiah(item.amount)} disetujui & saldo ditambahkan!'
            : 'Pengajuan top up ditolak.',
        isSuccess: approve,
      );
      await _loadQueue();
    } catch (e) {
      if (!mounted) return;
      showCenterSnackBar(
        context,
        FirebaseErrorMapper.toMessage(
          e,
          fallback: 'Gagal memproses verifikasi top up.',
        ),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  void _openProofViewer(String proofUrl) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: const Text('Bukti Transfer Bank'),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              InteractiveViewer(
                child: Image.network(
                  proofUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Gagal memuat foto bukti transfer.'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startChat(String peerUid, String peerName) {
    final user = FirebaseAuth.instance.currentUser;
    final myUid = user?.uid.trim() ?? '';
    if (myUid.isEmpty || peerUid.isEmpty || peerUid == myUid) return;
    final myName = (user?.displayName?.trim().isNotEmpty == true)
        ? user!.displayName!.trim()
        : (user?.email?.trim() ?? 'Tim Keuangan');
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pendingCount = _items.where((e) => e.isPending).length;
    final filtered = _items.where((item) {
      if (_filter == 'all') return true;
      return item.status == _filter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Top Up Saldo'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _isLoading ? null : _loadQueue,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadQueue,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                children: [
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    elevation: 0,
                    color: (_canProcess ? Colors.green : Colors.orange)
                        .withValues(alpha: 0.10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: (_canProcess ? Colors.green : Colors.orange)
                            .withValues(alpha: 0.40),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            _canProcess
                                ? Icons.verified_user_rounded
                                : Icons.lock_outline_rounded,
                            color: _canProcess ? Colors.green : Colors.orange,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _canProcess
                                  ? 'Akses Keuangan Aktif (Divisi 10/11) • $pendingCount menunggu verifikasi'
                                  : 'Mode Lihat Saja — Memerlukan Divisi 10 atau 11 (Keuangan)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (key, label) in const [
                        ('pending', 'Menunggu'),
                        ('approved', 'Disetujui'),
                        ('rejected', 'Ditolak'),
                        ('all', 'Semua'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _filter == key,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _filter = key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Text('Tidak ada pengajuan top up pada filter ini.'),
                      ),
                    )
                  else
                    ...filtered.map((item) => _buildCard(context, item)),
                ],
              ),
            ),
    );
  }

  Widget _buildCard(BuildContext context, _TopupQueueItem item) {
    final scheme = Theme.of(context).colorScheme;
    final badgeColor = WalletData.statusColor(item.status, scheme);
    final isBusy = _busyRequestId == item.requestId;
    final dt = DateFormatter.fromTimestampMs(item.createdAtMs);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.userName} (${item.userHandle})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Chat ${item.userName}',
                  icon: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                  onPressed: () => _startChat(item.uid, item.userName),
                ),
                Text(
                  WalletData.statusLabel(item.status),
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              CurrencyFormatter.formatRupiah(item.amount),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
            Text(
              '${item.methodLabel} • ${dt != null ? DateFormatter.formatDateTime(dt) : '-'}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            if (item.note != null) ...[
              const SizedBox(height: 4),
              Text('Catatan: ${item.note}', style: const TextStyle(fontSize: 12)),
            ],
            if (item.proofUrl != null) ...[
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _openProofViewer(item.proofUrl!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    item.proofUrl!,
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 60,
                      color: scheme.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: const Text('Gagal memuat bukti transfer'),
                    ),
                  ),
                ),
              ),
            ],
            if (!item.isPending && item.processedByLabel != null) ...[
              const SizedBox(height: 8),
              Text(
                'Diproses oleh: ${item.processedByLabel}'
                '${item.processNote != null ? ' • ${item.processNote}' : ''}',
                style: TextStyle(
                  fontSize: 11,
                  color: badgeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (item.isPending) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: (_canProcess && !isBusy)
                        ? () => unawaited(_processRequest(item, false))
                        : null,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Tolak'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: (_canProcess && !isBusy)
                        ? () => unawaited(_processRequest(item, true))
                        : null,
                    icon: isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Setujui & Tambah Saldo'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
