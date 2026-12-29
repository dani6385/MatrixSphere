import 'dart:async' as async;
import 'dart:async' show Future;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_services/services/unified_services.dart';

/// Centralized service for reading and writing Firebase Realtime Database (RTDB)
/// across Matrix Sphere, Seller Sphere, Shop Sphere, Admin Mikrotik, and Client Connect.
class RtdbService {
  final FirebaseDatabase _database;
  final FirebaseAuth _auth;

  RtdbService({
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _database = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get currentUid => _auth.currentUser?.uid;
  bool get isAuthenticated => currentUid != null;

  DatabaseReference ref(String path) => _database.ref(path);
  String? newKey(String path) => _database.ref(path).push().key;

// ===========================================================================
  // CHAT HELPERS
  // ===========================================================================

  Future<void> ensureChatParticipants(
    String chatId, {
    required String currentUid,
    String? peerId,
  }) {
    final updates = <String, Object?>{
      currentUid: true,
      if (peerId != null && peerId.trim().isNotEmpty) peerId.trim(): true,
    };
    return updateData('chats/$chatId/participants', updates);
  }

  Future<String> sendChatMessage(
    String chatId, {
    required String senderId,
    required String senderName,
    required String text,
  }) {
    return pushData('chats/$chatId/messages', <String, Object?>{
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'createdAt': ServerValue.timestamp,
    });
  }

  // ===========================================================================
  // GENERIC READ, WRITE, UPDATE, DELETE & STREAM HELPERS
  // ===========================================================================

  Future<DataSnapshot> getSnapshot(String path) async {
    try {
      return await _database.ref(path).get();
    } catch (e, stack) {
      _reportRtdbError('getSnapshot($path)', e, stack);
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getMap(String path) async {
    try {
      final snapshot = await _database.ref(path).get();
      if (!snapshot.exists || snapshot.value == null) return null;
      if (snapshot.value is Map) {
        return _castMap(snapshot.value!);
      }
      return null;
    } catch (e, stack) {
      _reportRtdbError('getMap($path)', e, stack);
      rethrow;
    }
  }

  async.Stream<Map<String, dynamic>?> watchMap(String path) {
    return _database.ref(path).onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return null;
      if (snapshot.value is Map) {
        return _castMap(snapshot.value!);
      }
      return null;
    });
  }

  Future<T?> getValue<T>(
    String path, {
    T Function(Map<String, dynamic> json, String key)? fromMap,
  }) async {
    try {
      final snapshot = await _database.ref(path).get();
      if (!snapshot.exists || snapshot.value == null) return null;

      if (fromMap != null && snapshot.value is Map) {
        final map = _castMap(snapshot.value!);
        return fromMap(map, snapshot.key ?? '');
      }
      return snapshot.value as T?;
    } catch (e, stack) {
      _reportRtdbError('getValue($path)', e, stack);
      rethrow;
    }
  }

  Future<List<T>> getList<T>(
    String path, {
    required T Function(Map<String, dynamic> json, String key) fromMap,
    String? orderByChild,
    Object? equalTo,
  }) async {
    try {
      Query query = _database.ref(path);
      if (orderByChild != null) {
        query = query.orderByChild(orderByChild);
        if (equalTo != null) {
          query = query.equalTo(equalTo);
        }
      }

      final snapshot = await query.get();
      if (!snapshot.exists || snapshot.value == null) return [];

      return _mapSnapshotToList(snapshot, fromMap);
    } catch (e, stack) {
      _reportRtdbError('getList($path)', e, stack);
      rethrow;
    }
  }

  async.Stream<T?> watchValue<T>(
    String path, {
    T Function(Map<String, dynamic> json, String key)? fromMap,
  }) {
    return _database.ref(path).onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return null;

      if (fromMap != null && snapshot.value is Map) {
        final map = _castMap(snapshot.value!);
        return fromMap(map, snapshot.key ?? '');
      }
      return snapshot.value as T?;
    });
  }

  async.Stream<List<T>> watchList<T>(
    String path, {
    required T Function(Map<String, dynamic> json, String key) fromMap,
    String? orderByChild,
    Object? equalTo,
  }) {
    Query query = _database.ref(path);
    if (orderByChild != null) {
      query = query.orderByChild(orderByChild);
      if (equalTo != null) {
        query = query.equalTo(equalTo);
      }
    }

    return query.onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) return <T>[];
      return _mapSnapshotToList(snapshot, fromMap);
    });
  }

  async.Stream<DatabaseEvent> stream(String path) {
    return _database.ref(path).onValue;
  }

  async.Stream<DatabaseEvent>? watchMatrixMemberEvent({String? uid}) {
    final String? targetUid = uid ?? currentUid;
    if (targetUid == null || targetUid.isEmpty) return null;
    return _database.ref('users/$targetUid').onValue;
  }

  Future<void> setData(String path, Object? value) async {
    try {
      await _database.ref(path).set(value);
    } catch (e, stack) {
      _reportRtdbError('setData($path)', e, stack);
      rethrow;
    }
  }

  Future<void> updateData(String path, Map<String, Object?> updates) async {
    try {
      await _database.ref(path).update(updates);
    } catch (e, stack) {
      _reportRtdbError('updateData($path)', e, stack);
      rethrow;
    }
  }

  Future<String> pushData(String path, Map<String, Object?> data) async {
    try {
      final newRef = _database.ref(path).push();
      await newRef.set(data);
      return newRef.key!;
    } catch (e, stack) {
      _reportRtdbError('pushData($path)', e, stack);
      rethrow;
    }
  }

  Future<void> removeData(String path) async {
    try {
      await _database.ref(path).remove();
    } catch (e, stack) {
      _reportRtdbError('removeData($path)', e, stack);
      rethrow;
    }
  }

  Future<void> multiPathUpdate(Map<String, Object?> pathsWithValues) async {
    try {
      await _database.ref().update(pathsWithValues);
    } catch (e, stack) {
      _reportRtdbError('multiPathUpdate', e, stack);
      rethrow;
    }
  }

  Future<TransactionResult> runTransaction(
    String path,
    TransactionResult Function(Object? currentData) updateHandler,
  ) async {
    try {
      return await _database
          .ref(path)
          .runTransaction(updateHandler as TransactionHandler);
    } catch (e, stack) {
      _reportRtdbError('runTransaction($path)', e, stack);
      rethrow;
    }
  }

  // ===========================================================================
  // DOMAIN HELPERS FOR ECOSYSTEM NODES
  // ===========================================================================

  Future<void> upsertUserProfile(
    String uid,
    Map<String, Object?> profileData,
  ) =>
      updateData('users/$uid', profileData);

  Future<void> setMatrixAttendance(
    String uid,
    String dateKey,
    Map<String, Object?> attendanceData,
  ) =>
      setData('attendance/matrix/$uid/$dateKey', attendanceData);

  static String productsPath(String shopId) => 'products/$shopId';

  static String productPath(String shopId, String productId) =>
      'products/$shopId/$productId';

  Future<String> createProduct({
    required String shopId,
    required Map<String, Object?> productData,
  }) =>
      pushData(productsPath(shopId), productData);

  Future<void> setProduct({
    required String shopId,
    required String productId,
    required Map<String, Object?> productData,
  }) =>
      setData(productPath(shopId, productId), productData);

  Future<void> updateProduct({
    required String shopId,
    required String productId,
    required Map<String, Object?> updates,
  }) =>
      updateData(productPath(shopId, productId), updates);

  Future<Map<String, dynamic>?> getProduct({
    required String shopId,
    required String productId,
  }) =>
      getMap(productPath(shopId, productId));

  Future<void> logStockChange(
    String productId,
    Map<String, Object?> logData,
  ) =>
      pushData('stock_logs/$productId', logData);

  Future<String> createOrder({
    required String shopId,
    required Map<String, Object?> items,
    required num totalAmount,
    Map<String, Object?> extraFields = const {},
  }) async {
    final uid = currentUid;
    if (uid == null) {
      throw StateError('User must be authenticated to create an order.');
    }

    final payload = <String, Object?>{
      'shopId': shopId,
      'buyerId': uid,
      'items': items,
      'totalAmount': totalAmount,
      'createdAt': ServerValue.timestamp,
      'status': 'pending',
      ...extraFields,
    };

    return pushData('orders', payload);
  }

  Future<void> updateOrderStatus(String orderId, String status) =>
      updateData('orders/$orderId', {'status': status});

  Future<void> upsertClientConnect(
    String uid,
    Map<String, Object?> clientData,
  ) =>
      updateData('client_connect/$uid', clientData);

  Future<String> createClientTicket({
    required String title,
    required String status,
    Map<String, Object?> extraFields = const {},
  }) async {
    final uid = currentUid;
    if (uid == null) {
      throw StateError('User must be authenticated to create a ticket.');
    }

    final payload = <String, Object?>{
      'clientUid': uid,
      'title': title,
      'status': status,
      'createdAt': ServerValue.timestamp,
      ...extraFields,
    };

    return pushData('client_tickets', payload);
  }

  /// Dialihkan ke AppTelemetryService agar tidak menduplikasi penyimpanan error di RTDB.
  Future<void> logAppError({
    required String source,
    required Object error,
    StackTrace? stackTrace,
  }) async {
    await UnifiedService.instance.recordCrash(
      error: error,
      stackTrace: stackTrace,
      reason: source,
      fatal: false,
    );
  }

  /// Menyimpan absensi secara terpadu di bawah `attendance/$scopeKey/$uid/$dateKey`
  /// Contoh `scopeKey`: `'matrix'` atau `'shop_$shopId'` (atau `'$shopId'`).
  Future<void> setAttendanceRecord({
    required String scopeKey,
    required String uid,
    required String dateKey,
    required Map<String, Object?> attendanceData,
    String? shopId,
  }) {
    final normalizedScope = scopeKey.trim();
    final payload = <String, Object?>{
      'uid': uid,
      'dateKey': dateKey,
      'scope': normalizedScope == 'matrix' ? 'matrix' : 'shop',
      if (shopId != null && shopId.isNotEmpty) 'shopId': shopId,
      'updatedAt': ServerValue.timestamp,
      ...attendanceData,
    };
    return setData('attendance/$normalizedScope/$uid/$dateKey', payload);
  }

  async.Stream<List<Map<String, dynamic>>> watchAttendanceRecords({
    required String scopeKey,
    String? uid,
  }) {
    final normalizedScope = scopeKey.trim();
    final targetPath = (uid != null && uid.isNotEmpty)
        ? 'attendance/$normalizedScope/$uid'
        : 'attendance/$normalizedScope';

    return _database.ref(targetPath).onValue.map((event) {
      final snapshot = event.snapshot;
      if (!snapshot.exists || snapshot.value == null) {
        return <Map<String, dynamic>>[];
      }

      final rows = <Map<String, dynamic>>[];
      if (uid != null && uid.isNotEmpty) {
        // Struktur: attendance/$scopeKey/$uid/$dateKey
        if (snapshot.value is Map) {
          final byDate = _castMap(snapshot.value!);
          for (final entry in byDate.entries) {
            if (entry.value is Map) {
              rows.add({
                'dateKey': entry.key,
                'uid': uid,
                ..._castMap(entry.value!),
              });
            }
          }
        }
      } else {
        // Struktur: attendance/$scopeKey/$uid/$dateKey
        if (snapshot.value is Map) {
          final byUser = _castMap(snapshot.value!);
          for (final userEntry in byUser.entries) {
            if (userEntry.value is Map) {
              final byDate = _castMap(userEntry.value!);
              for (final dateEntry in byDate.entries) {
                if (dateEntry.value is Map) {
                  rows.add({
                    'uid': userEntry.key,
                    'dateKey': dateEntry.key,
                    ..._castMap(dateEntry.value!),
                  });
                }
              }
            }
          }
        }
      }

      rows.sort((a, b) {
        final ta = (a['timestamp'] as num?)?.toInt() ?? 0;
        final tb = (b['timestamp'] as num?)?.toInt() ?? 0;
        return tb.compareTo(ta);
      });
      return rows;
    });
  }
  // ===========================================================================
  // INTERNAL MAPPING & ERROR REPORTING
  // ===========================================================================

  List<T> _mapSnapshotToList<T>(
    DataSnapshot snapshot,
    T Function(Map<String, dynamic> json, String key) fromMap,
  ) {
    final result = <T>[];
    for (final child in snapshot.children) {
      final key = child.key ?? '';
      if (child.value is Map) {
        result.add(fromMap(_castMap(child.value!), key));
      }
    }
    return result;
  }

  Map<String, dynamic> _castMap(Object raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map(
        (key, value) => MapEntry(key.toString(), _normalizeValue(value)),
      );
    }
    return <String, dynamic>{};
  }

  Object? _normalizeValue(Object? value) {
    if (value is Map) {
      return _castMap(value);
    }
    if (value is List) {
      return value.map(_normalizeValue).toList();
    }
    return value;
  }

  void _reportRtdbError(String method, Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('[RTDB] Error in $method: $error\n$stack');
    }
    async.unawaited(
      UnifiedService.instance.recordCrash(
        error: error,
        stackTrace: stack,
        reason: 'RtdbService:$method',
        fatal: false,
      ),
    );
  }
}

final rtdbService = RtdbService();
