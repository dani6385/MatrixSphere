import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'device_info_helper.dart';

enum MatrixAppSource {
  shopSphere('shop_sphere', 'Shop Sphere'),
  sellerSphere('seller_sphere', 'Seller Sphere'),
  adminMikrotik('admin_mikrotik', 'Admin Mikrotik'),
  clientConnect('client_connect', 'Client Connect'),
  matrixSphere('matrix_sphere', 'Matrix Sphere');

  final String key;
  final String label;
  const MatrixAppSource(this.key, this.label);
}

enum TelemetryLogLevel { info, warning, error, fatal }

class TelemetryRecord {
  final String id;
  final String appKey;
  final String appLabel;
  final String level;
  final String message;
  final String? error;
  final String? stackTrace;
  final String? uid;
  final String? route;
  final Map<String, dynamic> extra;
  final int timestamp;

  const TelemetryRecord({
    required this.id,
    required this.appKey,
    required this.appLabel,
    required this.level,
    required this.message,
    this.error,
    this.stackTrace,
    this.uid,
    this.route,
    this.extra = const {},
    required this.timestamp,
  });

  factory TelemetryRecord.fromMap(String id, Map<dynamic, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);
    final rawExtra = map['extra'];
    return TelemetryRecord(
      id: id,
      appKey: (map['appKey'] ?? 'unknown').toString(),
      appLabel: (map['appLabel'] ?? map['appKey'] ?? 'Unknown App').toString(),
      level: (map['level'] ?? 'info').toString(),
      message: (map['message'] ?? '').toString(),
      error: map['error']?.toString(),
      stackTrace: map['stackTrace']?.toString(),
      uid: map['uid']?.toString(),
      route: map['route']?.toString(),
      extra: rawExtra is Map
          ? rawExtra.map((k, v) => MapEntry(k.toString(), v))
          : const {},
      timestamp: int.tryParse(map['timestamp']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'appKey': appKey,
        'appLabel': appLabel,
        'level': level,
        'message': message,
        if (error != null) 'error': error,
        if (stackTrace != null) 'stackTrace': stackTrace,
        if (uid != null && uid!.isNotEmpty) 'uid': uid,
        if (route != null && route!.isNotEmpty) 'route': route,
        'extra': extra,
        'timestamp': timestamp,
      };
}

class AppTelemetryService {
  AppTelemetryService._();
  static final AppTelemetryService instance = AppTelemetryService._();

  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final FirebaseCrashlytics? _crashlytics = _tryGetCrashlytics();

  MatrixAppSource? _currentApp;
  String? _currentRoute;

  static FirebaseCrashlytics? _tryGetCrashlytics() {
    if (kIsWeb) return null;
    try {
      return FirebaseCrashlytics.instance;
    } catch (_) {
      return null;
    }
  }

  DatabaseReference get _logsRoot => _db.ref('telemetry/logs');
  DatabaseReference get _crashesRoot => _db.ref('telemetry/crashes');

  Future<void> _setCrashlyticsKeySafe(String key, Object value) async {
    if (kIsWeb || _crashlytics == null) return;
    try {
      await _crashlytics.setCustomKey(key, value);
    } catch (_) {}
  }

  Future<void> _bindDeviceToCrashlytics() async {
    if (kIsWeb || _crashlytics == null) return;
    final info = await DeviceInfoHelper.getDeviceInfo();
    for (final entry in info.entries) {
      await _setCrashlyticsKeySafe('device_${entry.key}', entry.value);
    }
  }

  void setCurrentRoute(String? route) {
    _currentRoute = route;
    if (_currentApp != null) {
      unawaited(_setCrashlyticsKeySafe('current_route', route ?? ''));
    }
  }

  /// Dipanggil di awal `main()` tiap aplikasi sebelum `runApp`.
  Future<void> initializeForApp(
    MatrixAppSource app, {
    bool isReleaseMode = !kDebugMode,
  }) async {
    _currentApp = app;

    if (!kIsWeb && _crashlytics != null) {
      try {
        await _crashlytics.setCrashlyticsCollectionEnabled(isReleaseMode);
      } catch (_) {}
      await _setCrashlyticsKeySafe('app_key', app.key);
      await _setCrashlyticsKeySafe('app_label', app.label);
      await _bindDeviceToCrashlytics();

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        try {
          await _crashlytics.setUserIdentifier(uid);
        } catch (_) {}
      }
    }

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      unawaited(
        recordCrash(
          app: app,
          error: details.exception,
          stackTrace: details.stack,
          reason: details.context?.toDescription() ?? 'FlutterError',
          fatal: true,
        ),
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(
        recordCrash(
          app: app,
          error: error,
          stackTrace: stack,
          reason: 'PlatformDispatcher.onError',
          fatal: true,
        ),
      );
      return true;
    };

    await recordLog(
      app: app,
      level: TelemetryLogLevel.info,
      message: '${app.label} diinisialisasi',
    );
  }

  /// Mencatat log biasa / warning / error non-fatal beserta metadata perangkat.
  Future<void> recordLog({
    required MatrixAppSource app,
    required TelemetryLogLevel level,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, dynamic> extra = const {},
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final now = DateTime.now().millisecondsSinceEpoch;
    final formattedLine = '[${app.key}][${level.name.toUpperCase()}] $message';
    final device = await DeviceInfoHelper.getDeviceInfo();

    if (!kIsWeb && _crashlytics != null) {
      try {
        await _crashlytics.log(formattedLine);
        if (error != null && level.index >= TelemetryLogLevel.error.index) {
          await _bindDeviceToCrashlytics();
          await _crashlytics.recordError(
            error,
            stackTrace,
            reason: message,
            fatal: false,
          );
        }
      } catch (_) {}
    }

    if (Firebase.apps.isEmpty) return;

    try {
      final ref = _logsRoot.child(app.key).push();
      final record = TelemetryRecord(
        id: ref.key ?? now.toString(),
        appKey: app.key,
        appLabel: app.label,
        level: level.name,
        message: message,
        error: error?.toString(),
        stackTrace: stackTrace?.toString(),
        uid: uid,
        route: _currentRoute,
        extra: <String, dynamic>{
          'device': device,
          ...extra,
        },
        timestamp: now,
      );
      await ref.set(record.toMap());
    } catch (_) {}
  }

  /// Mencatat crash / exception ke Crashlytics & Realtime Database beserta info perangkat.
  Future<void> recordCrash({
    required MatrixAppSource app,
    required Object error,
    StackTrace? stackTrace,
    String? reason,
    bool fatal = true,
    Map<String, dynamic> extra = const {},
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final now = DateTime.now().millisecondsSinceEpoch;
    final device = await DeviceInfoHelper.getDeviceInfo();

    if (!kIsWeb && _crashlytics != null) {
      try {
        await _setCrashlyticsKeySafe('app_key', app.key);
        await _setCrashlyticsKeySafe('app_label', app.label);
        await _bindDeviceToCrashlytics();
        if (uid != null && uid.isNotEmpty) {
          await _crashlytics.setUserIdentifier(uid);
        }
        await _crashlytics.recordError(
          error,
          stackTrace,
          reason: reason ?? 'Crash di ${app.label}',
          fatal: fatal,
        );
      } catch (_) {}
    }

    if (Firebase.apps.isEmpty) return;

    try {
      final ref = _crashesRoot.child(app.key).push();
      final record = TelemetryRecord(
        id: ref.key ?? now.toString(),
        appKey: app.key,
        appLabel: app.label,
        level:
            fatal ? TelemetryLogLevel.fatal.name : TelemetryLogLevel.error.name,
        message: reason ?? error.toString(),
        error: error.toString(),
        stackTrace: stackTrace?.toString(),
        uid: uid,
        route: _currentRoute,
        extra: <String, dynamic>{
          'device': device,
          ...extra,
        },
        timestamp: now,
      );
      await ref.set(record.toMap());
    } catch (_) {}
  }

  /// Menghapus 1 record crash/log dari RTDB setelah diperbaiki.
  Future<void> deleteRecord({
    required String appKey,
    required String recordId,
    bool isLog = false,
  }) async {
    final root = isLog ? _logsRoot : _crashesRoot;
    await root.child(appKey).child(recordId).remove();
  }

  /// Menghapus semua record crash/log untuk satu aplikasi (atau semua 5 aplikasi).
  Future<void> clearRecords({
    MatrixAppSource? filterApp,
    bool isLog = false,
  }) async {
    final root = isLog ? _logsRoot : _crashesRoot;
    if (filterApp != null) {
      await root.child(filterApp.key).remove();
    } else {
      for (final app in MatrixAppSource.values) {
        await root.child(app.key).remove();
      }
    }
  }

  /// [Khusus Matrix Sphere] Stream crash dari 1 aplikasi atau seluruh 5 aplikasi.
  Stream<List<TelemetryRecord>> watchCrashes({
    MatrixAppSource? filterApp,
    int limit = 100,
  }) {
    final targets = filterApp != null
        ? <MatrixAppSource>[filterApp]
        : MatrixAppSource.values;

    final controller = StreamController<List<TelemetryRecord>>.broadcast();
    final Map<String, List<TelemetryRecord>> latestByApp = {
      for (final app in targets) app.key: <TelemetryRecord>[],
    };
    final List<StreamSubscription<DatabaseEvent>> subs = [];

    void emitMerged() {
      if (controller.isClosed) return;
      final combined = <TelemetryRecord>[];
      for (final list in latestByApp.values) {
        combined.addAll(list);
      }
      combined.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      controller.add(combined.take(limit).toList());
    }

    controller.onListen = () {
      for (final app in targets) {
        final query = _crashesRoot
            .child(app.key)
            .orderByChild('timestamp')
            .limitToLast(limit);

        final sub = query.onValue.listen(
          (event) {
            final parsed = <TelemetryRecord>[];
            final val = event.snapshot.value;
            if (val is Map) {
              val.forEach((key, item) {
                if (item is Map) {
                  parsed.add(TelemetryRecord.fromMap(key.toString(), item));
                }
              });
            }
            latestByApp[app.key] = parsed;
            emitMerged();
          },
          onError: controller.addError,
        );
        subs.add(sub);
      }
    };

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      subs.clear();
    };

    return controller.stream;
  }

  /// [Khusus Matrix Sphere] Stream log dari 1 aplikasi atau seluruh 5 aplikasi.
  Stream<List<TelemetryRecord>> watchLogs({
    MatrixAppSource? filterApp,
    int limit = 100,
  }) {
    final targets = filterApp != null
        ? <MatrixAppSource>[filterApp]
        : MatrixAppSource.values;

    final controller = StreamController<List<TelemetryRecord>>.broadcast();
    final Map<String, List<TelemetryRecord>> latestByApp = {
      for (final app in targets) app.key: <TelemetryRecord>[],
    };
    final List<StreamSubscription<DatabaseEvent>> subs = [];

    void emitMerged() {
      if (controller.isClosed) return;
      final combined = <TelemetryRecord>[];
      for (final list in latestByApp.values) {
        combined.addAll(list);
      }
      combined.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      controller.add(combined.take(limit).toList());
    }

    controller.onListen = () {
      for (final app in targets) {
        final query = _logsRoot
            .child(app.key)
            .orderByChild('timestamp')
            .limitToLast(limit);

        final sub = query.onValue.listen(
          (event) {
            final parsed = <TelemetryRecord>[];
            final val = event.snapshot.value;
            if (val is Map) {
              val.forEach((key, item) {
                if (item is Map) {
                  parsed.add(TelemetryRecord.fromMap(key.toString(), item));
                }
              });
            }
            latestByApp[app.key] = parsed;
            emitMerged();
          },
          onError: controller.addError,
        );
        subs.add(sub);
      }
    };

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      subs.clear();
    };

    return controller.stream;
  }
}
