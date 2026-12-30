import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_services/firebase/rtdb_service.dart';

/// Model kontak pembeli / lawan chat yang tersimpan agar tidak perlu scan QR berulang.
class SavedContact {
  final String uid;
  final String name;
  final String? phone;
  final String? note;
  final int updatedAt;

  /// Sumber data: `'saved'` (disimpan manual/QR), `'chat'`, atau `'order'`.
  final String source;

  const SavedContact({
    required this.uid,
    required this.name,
    this.phone,
    this.note,
    this.updatedAt = 0,
    this.source = 'saved',
  });

  String get displayName => name.trim().isNotEmpty ? name.trim() : uid;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'uid': uid.trim(),
        'name': name.trim(),
        if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
        if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
        'updatedAt': updatedAt,
        'source': 'saved',
      };

  factory SavedContact.fromJson(Map<String, dynamic> json) {
    String? clean(Object? raw) {
      if (raw == null) return null;
      final text = raw.toString().trim();
      return text.isEmpty ? null : text;
    }

    int parseInt(Object? raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return int.tryParse('$raw') ?? 0;
    }

    return SavedContact(
      uid: clean(json['uid']) ?? '',
      name: clean(json['name']) ?? '',
      phone: clean(json['phone']),
      note: clean(json['note']),
      updatedAt: parseInt(json['updatedAt']),
      source: clean(json['source']) ?? 'saved',
    );
  }
}

/// Penyimpanan kontak lokal (SharedPreferences) per akun aktif,
/// dapat digabungkan dengan riwayat chat (`chats/user_chats/$ownerUid`) dan riwayat order.
class SavedContactsService {
  SavedContactsService._();

  static final SavedContactsService instance = SavedContactsService._();

  String _storageKey(String ownerUid) => 'saved_contacts_v1_${ownerUid.trim()}';

  Future<List<SavedContact>> loadSavedContacts(String ownerUid) async {
    final cleanOwner = ownerUid.trim();
    if (cleanOwner.isEmpty) return const <SavedContact>[];

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(cleanOwner));
      if (raw == null || raw.trim().isEmpty) return const <SavedContact>[];

      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <SavedContact>[];

      final list = <SavedContact>[];
      for (final entry in decoded) {
        if (entry is Map) {
          final contact = SavedContact.fromJson(
            Map<String, dynamic>.from(entry),
          );
          if (contact.uid.isNotEmpty) {
            list.add(contact);
          }
        }
      }
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    } catch (_) {
      return const <SavedContact>[];
    }
  }

  Future<void> _persist(String ownerUid, List<SavedContact> contacts) async {
    final cleanOwner = ownerUid.trim();
    if (cleanOwner.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(contacts.map((c) => c.toJson()).toList());
    await prefs.setString(_storageKey(cleanOwner), encoded);
  }

  /// Menambah atau memperbarui kontak berdasarkan `uid`.
  Future<List<SavedContact>> upsertContact({
    required String ownerUid,
    required SavedContact contact,
  }) async {
    final uid = contact.uid.trim();
    if (ownerUid.trim().isEmpty || uid.isEmpty) {
      return loadSavedContacts(ownerUid);
    }

    final current = List<SavedContact>.from(await loadSavedContacts(ownerUid));
    final idx = current.indexWhere((c) => c.uid == uid);
    final existing = idx >= 0 ? current[idx] : null;
    final merged = SavedContact(
      uid: uid,
      name: contact.name.trim().isNotEmpty
          ? contact.name.trim()
          : (existing?.name ?? ''),
      phone: (contact.phone?.trim().isNotEmpty == true)
          ? contact.phone!.trim()
          : existing?.phone,
      note: (contact.note?.trim().isNotEmpty == true)
          ? contact.note!.trim()
          : existing?.note,
      updatedAt: contact.updatedAt > 0
          ? contact.updatedAt
          : DateTime.now().millisecondsSinceEpoch,
      source: 'saved',
    );

    if (idx >= 0) {
      current[idx] = merged;
    } else {
      current.insert(0, merged);
    }
    current.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _persist(ownerUid, current);
    return current;
  }

  /// Menghapus kontak tersimpan berdasarkan `uid`.
  Future<List<SavedContact>> removeContact({
    required String ownerUid,
    required String contactUid,
  }) async {
    final cleanTarget = contactUid.trim();
    final current = (await loadSavedContacts(ownerUid))
        .where((c) => c.uid != cleanTarget)
        .toList();
    await _persist(ownerUid, current);
    return current;
  }

  /// Mengambil daftar kontak gabungan: kontak tersimpan + riwayat chat + [extraContacts].
  /// Kontak dengan `uid` yang sama dideduplikasi dengan prioritas: `saved` > `extra` > `chat`.
  Future<List<SavedContact>> loadMergedContacts({
    required String ownerUid,
    bool includeChatHistory = true,
    List<SavedContact> extraContacts = const <SavedContact>[],
  }) async {
    final byUid = <String, SavedContact>{};

    final saved = await loadSavedContacts(ownerUid);
    for (final contact in saved) {
      byUid[contact.uid] = contact;
    }

    for (final contact in extraContacts) {
      final uid = contact.uid.trim();
      if (uid.isEmpty || uid == ownerUid || uid == '-') continue;
      byUid.putIfAbsent(uid, () => contact);
    }

    if (includeChatHistory && ownerUid.trim().isNotEmpty) {
      try {
        final chatMap = await rtdbService.getMap('chats/user_chats/$ownerUid');
        if (chatMap != null) {
          for (final raw in chatMap.values) {
            if (raw is! Map) continue;
            final peerId = (raw['peerId'] ?? '').toString().trim();
            if (peerId.isEmpty || peerId == ownerUid) continue;
            final peerName = (raw['peerName'] ?? '').toString().trim();
            final rawUpdated = raw['updatedAt'];
            final updatedAt = rawUpdated is int
                ? rawUpdated
                : rawUpdated is num
                    ? rawUpdated.toInt()
                    : int.tryParse('$rawUpdated') ?? 0;

            byUid.putIfAbsent(
              peerId,
              () => SavedContact(
                uid: peerId,
                name: peerName,
                updatedAt: updatedAt,
                source: 'chat',
              ),
            );
          }
        }
      } catch (_) {
        // Riwayat chat opsional bila offline/permission belum tersedia.
      }
    }

    final result = byUid.values.toList();
    result.sort((a, b) {
      if (a.source == 'saved' && b.source != 'saved') return -1;
      if (a.source != 'saved' && b.source == 'saved') return 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return result;
  }
}
