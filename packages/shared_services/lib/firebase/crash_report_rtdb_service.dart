import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class CrashReportRecord {
  final String id;
  final String appKey;
  final String appTitle;
  final String packageName;
  final String reason;
  final String message;
  final String? stackTrace;
  final bool fatal;
  final String? uid;
  final int createdAt;

  const CrashReportRecord({
    required this.id,
    required this.appKey,
    required this.appTitle,
    required this.packageName,
    required this.reason,
    required this.message,
    this.stackTrace,
    required this.fatal,
    this.uid,
    required this.createdAt,
  });

  DateTime get timestamp =>
      createdAt > 0 ? DateTime.fromMillisecondsSinceEpoch(createdAt) : DateTime.now();

  factory CrashReportRecord.fromMap(String id, Map<dynamic, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    final int createdAtMs = rawCreatedAt is int
        ? rawCreatedAt
        : rawCreatedAt is num
            ? rawCreatedAt.toInt()
            : 0;

    return CrashReportRecord(
      id: id,
      appKey: (map['appKey'] ?? '').toString(),
      appTitle: (map['appTitle'] ?? '').toString(),
      packageName: (map['packageName'] ?? '').toString(),
      reason: (map['reason'] ?? 'unknown_error').toString(),
      message: (map['message'] ?? '').toString(),
      stackTrace: map['stackTrace']?.toString(),
      fatal: map['fatal'] == true,
      uid: map['uid']?.toString(),
      createdAt: createdAtMs,
    );
  }
}

class CrashReportRtdbService {
  final DatabaseReference _db;
  final FirebaseAuth _auth;

  CrashReportRtdbService({
    DatabaseReference? db,
    FirebaseAuth? auth,
  })  : _db = db ?? FirebaseDatabase.instance.ref(),
        _auth = auth ?? FirebaseAuth.instance;

  DatabaseReference _appReportsRef(String appKey) =>
      _db.child('crash_reports/$appKey');

  /// Menyimpan laporan error ke Realtime Database di bawah `crash_reports/<appKey>`.
  Future<void> saveReport({
    required String appKey,
    required String appTitle,
    required String packageName,
    required String reason,
    required String message,
    StackTrace? stackTrace,
    bool fatal = false,
  }) async {
    final String? currentUid = _auth.currentUser?.uid;
    final String? trimmedStack = stackTrace?.toString();
    final String? safeStack = (trimmedStack != null && trimmedStack.length > 2000)
        ? trimmedStack.substring(0, 2000)
        : trimmedStack;

    final ref = _appReportsRef(appKey).push();
    await ref.set({
      'appKey': appKey,
      'appTitle': appTitle,
      'packageName': packageName,
      'reason': reason,
      'message': message,
      'stackTrace': safeStack,
      'fatal': fatal,
      'uid': currentUid,
      'createdAt': ServerValue.timestamp,
    });
  }

  /// Membaca laporan error secara real-time untuk satu aplikasi (`appKey`).
  Stream<List<CrashReportRecord>> watchReportsByApp(
    String appKey, {
    int limit = 50,
  }) {
    return _appReportsRef(appKey)
        .orderByChild('createdAt')
        .limitToLast(limit)
        .onValue
        .map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return <CrashReportRecord>[];

      final records = <CrashReportRecord>[];
      raw.forEach((key, value) {
        if (value is Map) {
          records.add(CrashReportRecord.fromMap(key.toString(), value));
        }
      });

      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return records;
    });
  }

  /// Membaca laporan error secara real-time dari banyak aplikasi sekaligus.
  Stream<List<CrashReportRecord>> watchReportsForApps(
    List<String> appKeys, {
    int limitPerApp = 30,
  }) {
    final controller = StreamController<List<CrashReportRecord>>.broadcast();
    final Map<String, List<CrashReportRecord>> latestByApp = {
      for (final key in appKeys) key: <CrashReportRecord>[],
    };
    final List<StreamSubscription<List<CrashReportRecord>>> subs = [];

    void emitMerged() {
      if (controller.isClosed) return;
      final merged = <CrashReportRecord>[];
      for (final list in latestByApp.values) {
        merged.addAll(list);
      }
      merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      controller.add(merged);
    }

    controller.onListen = () {
      for (final key in appKeys) {
        final sub = watchReportsByApp(key, limit: limitPerApp).listen(
          (list) {
            latestByApp[key] = list;
            emitMerged();
          },
          onError: (Object error, StackTrace stack) {
            if (!controller.isClosed) {
              controller.addError(error, stack);
            }
          },
        );
        subs.add(sub);
      }
    };

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      subs.clear();
      if (!controller.isClosed) {
        await controller.close();
      }
    };

    return controller.stream;
  }

  /// Menghapus seluruh laporan pada satu `appKey` (opsional untuk pembersihan).
  Future<void> clearReportsForApp(String appKey) async {
    await _appReportsRef(appKey).remove();
  }
}

final crashReportRtdbService = CrashReportRtdbService();