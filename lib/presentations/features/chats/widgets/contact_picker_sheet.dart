import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'chat_room_body.dart';

/// Membuat ID ruang chat terpisah antara user↔user (`min_max`) dan
/// pembeli↔toko (`shop_{shopId}_buyer_{buyerUid}`).
String buildShopOrderChatId({
  required String shopId,
  required String buyerUid,
}) {
  String sanitize(String raw) =>
      raw.trim().replaceAll(RegExp(r'[.#$\[\]/\s]+'), '_');
  return 'shop_${sanitize(shopId)}_buyer_${sanitize(buyerUid)}';
}

/// Membuka ruang chat toko (`shop_order`) dalam satu ruang untuk
/// `shopId` + `buyerUid`, mencatat pekerja pengambil order (`assignedWorkerUid`),
/// serta mengaktifkan mode pantau (read-only) untuk admin seller / pekerja lain.
Future<void> openShopOrderChat(
  BuildContext context, {
  required String currentUserId,
  required String currentUserName,
  required String shopId,
  required String buyerUid,
  String? buyerName,
  String? orderId,
  String? assignedWorkerUid,
  String? assignedWorkerName,
}) async {
  final myUid = currentUserId.trim();
  final cleanShopId = shopId.trim();
  final cleanBuyerUid = buyerUid.trim();
  if (myUid.isEmpty || cleanShopId.isEmpty || cleanBuyerUid.isEmpty) return;

  final resolvedBuyerName =
      (buyerName != null && buyerName.trim().isNotEmpty)
          ? buyerName.trim()
          : 'Pembeli';
  final cleanOrderId = orderId?.trim() ?? '';
  final chatId = buildShopOrderChatId(
    shopId: cleanShopId,
    buyerUid: cleanBuyerUid,
  );
  final nowMs = DateTime.now().millisecondsSinceEpoch;

  String effectiveWorkerUid = assignedWorkerUid?.trim() ?? '';
  String effectiveWorkerName = assignedWorkerName?.trim() ?? '';

  try {
    final existing = await rtdbService.getMap('chats/rooms/$chatId');
    final existingWorkerUid =
        (existing?['assignedWorkerUid'] ?? '').toString().trim();
    final existingWorkerName =
        (existing?['assignedWorkerName'] ?? '').toString().trim();

    if (effectiveWorkerUid.isEmpty && existingWorkerUid.isNotEmpty) {
      effectiveWorkerUid = existingWorkerUid;
      effectiveWorkerName = existingWorkerName;
    }

    final metadata = <String, dynamic>{
      'chatType': 'shop_order',
      'shopId': cleanShopId,
      'buyerUid': cleanBuyerUid,
      'buyerName': resolvedBuyerName,
      if (cleanOrderId.isNotEmpty) 'orderId': cleanOrderId,
      if (effectiveWorkerUid.isNotEmpty) 'assignedWorkerUid': effectiveWorkerUid,
      if (effectiveWorkerName.isNotEmpty)
        'assignedWorkerName': effectiveWorkerName,
      'updatedAt': nowMs,
    };

    final canWriteRoomMeta = existing == null ||
        myUid == cleanBuyerUid ||
        myUid == effectiveWorkerUid;

    if (canWriteRoomMeta) {
      await rtdbService.updateData('chats/rooms/$chatId', metadata);
      await rtdbService.updateData(
        'chats/rooms/$chatId/participants',
        <String, dynamic>{
          cleanBuyerUid: true,
          if (effectiveWorkerUid.isNotEmpty) effectiveWorkerUid: true,
        },
      );
      await rtdbService.updateData(
        'chats/shop_chats/$cleanShopId/$chatId',
        <String, dynamic>{
          'chatId': chatId,
          ...metadata,
        },
      );
    }
  } catch (_) {
    // Tetap lanjut buka dalam mode pantau bila baca/tulis metadata terbatas.
  }

  final isBuyer = myUid == cleanBuyerUid;
  final isAssignedWorker =
      effectiveWorkerUid.isNotEmpty && myUid == effectiveWorkerUid;
  final isReadOnly = !isBuyer && !isAssignedWorker;
  final peerId = isBuyer ? effectiveWorkerUid : cleanBuyerUid;
  final peerTitle = isBuyer
      ? (effectiveWorkerName.isNotEmpty
          ? '$effectiveWorkerName ($cleanShopId)'
          : cleanShopId)
      : '$resolvedBuyerName • $cleanShopId';

  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: const Color(0xFF0B141A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B141A),
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                peerTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
              Text(
                isReadOnly
                    ? 'Mode Pantau Admin Seller'
                    : (cleanOrderId.isNotEmpty ? cleanOrderId : cleanShopId),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFFAEBAC1),
                ),
              ),
            ],
          ),
        ),
        body: ChatRoomBody(
          chatId: chatId,
          peerId: peerId,
          peerName: peerTitle,
          currentUserId: myUid,
          currentUserName: currentUserName,
          chatType: 'shop_order',
          shopId: cleanShopId,
          orderId: cleanOrderId.isNotEmpty ? cleanOrderId : null,
          buyerUid: cleanBuyerUid,
          assignedWorkerUid:
              effectiveWorkerUid.isNotEmpty ? effectiveWorkerUid : null,
          assignedWorkerName:
              effectiveWorkerName.isNotEmpty ? effectiveWorkerName : null,
          readOnly: isReadOnly,
        ),
      ),
    ),
  );
}

/// Membuat/memperbarui node ruang chat 1-on-1 lalu membuka [ChatRoomBody].
Future<void> openDirectChat(
  BuildContext context, {
  required String currentUserId,
  required String currentUserName,
  required String peerId,
  String? peerName,
}) async {
  final myUid = currentUserId.trim();
  final targetUid = peerId.trim();
  if (myUid.isEmpty || targetUid.isEmpty) return;

  final resolvedName =
      (peerName != null && peerName.trim().isNotEmpty)
          ? peerName.trim()
          : 'Obrolan';
  final sortedIds = [myUid, targetUid]..sort();
  final chatId = '${sortedIds[0]}_${sortedIds[1]}';
  final nowMs = DateTime.now().millisecondsSinceEpoch;

  try {
    await rtdbService.updateData('chats/rooms/$chatId/participants', <String, dynamic>{
      myUid: true,
      targetUid: true,
    });
    await rtdbService.updateData('chats/user_chats/$myUid/$chatId', <String, dynamic>{
      'peerId': targetUid,
      'peerName': resolvedName,
      'lastMessage': '',
      'updatedAt': nowMs,
      'unreadCount': 0,
    });
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal membuat ruang obrolan: $e')),
    );
    return;
  }

  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: const Color(0xFF0B141A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B141A),
          foregroundColor: Colors.white,
          title: Text(resolvedName),
        ),
        body: ChatRoomBody(
          chatId: chatId,
          peerId: targetUid,
          peerName: resolvedName,
          currentUserId: myUid,
          currentUserName: currentUserName,
        ),
      ),
    ),
  );
}

/// Modal bottom sheet untuk mengelola & memilih kontak pembeli / lawan chat
/// agar user tidak perlu scan QR UID berulang kali.
class ContactPickerSheet extends StatefulWidget {
  final String ownerUid;
  final String title;
  final String selectButtonLabel;
  final List<SavedContact> extraContacts;
  final bool showChatAction;
  final ValueChanged<SavedContact>? onChatContact;

  const ContactPickerSheet({
    super.key,
    required this.ownerUid,
    this.title = 'Kontak Pembeli',
    this.selectButtonLabel = 'Pilih',
    this.extraContacts = const <SavedContact>[],
    this.showChatAction = true,
    this.onChatContact,
  });

  static Future<SavedContact?> show(
    BuildContext context, {
    required String ownerUid,
    String title = 'Kontak Pembeli',
    String selectButtonLabel = 'Pilih',
    List<SavedContact> extraContacts = const <SavedContact>[],
    bool showChatAction = true,
    ValueChanged<SavedContact>? onChatContact,
  }) {
    return showModalBottomSheet<SavedContact>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ContactPickerSheet(
        ownerUid: ownerUid,
        title: title,
        selectButtonLabel: selectButtonLabel,
        extraContacts: extraContacts,
        showChatAction: showChatAction,
        onChatContact: onChatContact,
      ),
    );
  }

  @override
  State<ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<ContactPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final SavedContactsService _service = SavedContactsService.instance;

  List<SavedContact> _contacts = const <SavedContact>[];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);
    final merged = await _service.loadMergedContacts(
      ownerUid: widget.ownerUid,
      extraContacts: widget.extraContacts,
    );
    if (!mounted) return;
    setState(() {
      _contacts = merged;
      _isLoading = false;
    });
  }

  Future<void> _openAddOrEditDialog({SavedContact? existing}) async {
    final uidCtrl = TextEditingController(text: existing?.uid ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    Future<void> scanQr(StateSetter setDialogState) async {
      final raw = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const QrScanPage()),
      );
      if (raw == null || raw.trim().isEmpty) return;
      final parsed = parseUserQrPayload(raw);
      if (parsed == null) return;
      setDialogState(() {
        uidCtrl.text = parsed.uid;
        if (parsed.name != null && nameCtrl.text.trim().isEmpty) {
          nameCtrl.text = parsed.name!;
        }
      });
    }

    final saved = await showDialog<SavedContact>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Kontak' : 'Edit Kontak'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: uidCtrl,
                  readOnly: existing != null,
                  decoration: InputDecoration(
                    labelText: 'UID Pengguna *',
                    hintText: 'Masukkan atau scan QR UID',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: existing == null
                        ? IconButton(
                            tooltip: 'Scan QR UID',
                            onPressed: () => scanQr(setDialogState),
                            icon: const Icon(Icons.qr_code_scanner_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kontak',
                    hintText: 'Mis. Budi Santoso',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'No. HP (opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final uid = uidCtrl.text.trim();
                if (uid.isEmpty) return;
                Navigator.of(dialogContext).pop(
                  SavedContact(
                    uid: uid,
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    note: noteCtrl.text.trim(),
                    updatedAt: DateTime.now().millisecondsSinceEpoch,
                    source: 'saved',
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    uidCtrl.dispose();
    nameCtrl.dispose();
    phoneCtrl.dispose();
    noteCtrl.dispose();

    if (saved == null || !mounted) return;
    await _service.upsertContact(ownerUid: widget.ownerUid, contact: saved);
    await _loadContacts();
  }

  Future<void> _deleteContact(SavedContact contact) async {
    await _service.removeContact(
      ownerUid: widget.ownerUid,
      contactUid: contact.uid,
    );
    await _loadContacts();
  }

  String _sourceLabel(String source) {
    return switch (source) {
      'saved' => 'Tersimpan',
      'order' => 'Riwayat Order',
      'chat' => 'Riwayat Chat',
      _ => source,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _contacts
        : _contacts.where((c) {
            return c.name.toLowerCase().contains(q) ||
                c.uid.toLowerCase().contains(q) ||
                (c.phone?.toLowerCase().contains(q) ?? false);
          }).toList();

    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _openAddOrEditDialog(),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Cari nama, UID, atau no. HP...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: _isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.contacts_outlined,
                              size: 44,
                              color: scheme.onSurfaceVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text('Belum ada kontak tersimpan.'),
                            const SizedBox(height: 4),
                            Text(
                              'Tambahkan via input UID atau scan QR sekali '
                              'untuk dipakai ulang.',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final contact = filtered[index];
                        final initials =
                            contact.displayName.characters.first.toUpperCase();
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          leading: CircleAvatar(
                            backgroundColor:
                                scheme.primary.withValues(alpha: 0.12),
                            child: Text(
                              initials,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                          title: Text(
                            contact.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'UID: ${contact.uid}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                [
                                  _sourceLabel(contact.source),
                                  if (contact.phone?.isNotEmpty == true)
                                    contact.phone!,
                                  if (contact.note?.isNotEmpty == true)
                                    contact.note!,
                                ].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.of(context).pop(contact),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.showChatAction &&
                                  widget.onChatContact != null)
                                IconButton(
                                  tooltip: 'Chat',
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    widget.onChatContact!(contact);
                                  },
                                  icon: Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: scheme.primary,
                                    size: 20,
                                  ),
                                ),
                              PopupMenuButton<String>(
                                tooltip: 'Opsi kontak',
                                onSelected: (action) {
                                  switch (action) {
                                    case 'select':
                                      Navigator.of(context).pop(contact);
                                      break;
                                    case 'save_edit':
                                      _openAddOrEditDialog(existing: contact);
                                      break;
                                    case 'delete':
                                      _deleteContact(contact);
                                      break;
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'select',
                                    child: Text(widget.selectButtonLabel),
                                  ),
                                  PopupMenuItem(
                                    value: 'save_edit',
                                    child: Text(
                                      contact.source == 'saved'
                                          ? 'Edit Kontak'
                                          : 'Simpan ke Kontak',
                                    ),
                                  ),
                                  if (contact.source == 'saved')
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Hapus Kontak'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
