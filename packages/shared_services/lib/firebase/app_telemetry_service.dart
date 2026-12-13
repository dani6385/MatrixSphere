import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'crashlytics_service.dart';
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

  static MatrixAppSource fromKey(String key) {
    return MatrixAppSource.values.firstWhere(
      (e) => e.key == key,
      orElse: () => MatrixAppSource.matrixSphere,
    );
  }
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

/// Orkestrator utama log & crash lintas ekosistem Matrix Sphere.
/// Mengunggah secara paralel ke Firebase Crashlytics dan RTDB (`telemetry/logs` & `telemetry/crashes`).
class AppTelemetryService {
  AppTelemetryService._();
  static final AppTelemetryService instance = AppTelemetryService._();

  final FirebaseDatabase _db = FirebaseDatabase.instance;

  MatrixAppSource? _currentApp;
  String? _currentRoute;

  MatrixAppSource get activeApp => _currentApp ?? MatrixAppSource.matrixSphere;
  String? get currentRoute => _currentRoute;

  DatabaseReference get _logsRoot => _db.ref('telemetry/logs');
  DatabaseReference get _crashesRoot => _db.ref('telemetry/crashes');

  String _trimStackTrace(StackTrace? stackTrace, {int maxLength = 3500}) {
    final raw = stackTrace?.toString() ?? '';
    if (raw.length <= maxLength) return raw;
    return raw.substring(0, maxLength);
  }

  void setCurrentRoute(String? route) {
    _currentRoute = route;
    unawaited(crashlyticsService.setCustomKey('current_route', route ?? ''));
  }

  /// Mengikat identitas user ke Crashlytics setelah login/register berhasil.
  Future<void> bindUser(String uid, {MatrixAppSource? app}) async {
    final targetApp = app ?? activeApp;
    await crashlyticsService.setUserIdentifier(uid);
    await crashlyticsService.setCustomKey('app_key', targetApp.key);
    await crashlyticsService.setCustomKey('app_name', targetApp.key);
    await crashlyticsService.setCustomKey('app_label', targetApp.label);
  }

  /// Dipanggil satu kali di awal `main()` tiap aplikasi setelah `Firebase.initializeApp()`.
  Future<void> initializeForApp(
    MatrixAppSource app, {
    bool enableCrashlyticsInDebug = false,
  }) async {
    _currentApp = app;

    await crashlyticsService.configure(
      appKey: app.key,
      appLabel: app.label,
      enableInDebug: enableCrashlyticsInDebug,
    );

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      unawaited(
        recordCrash(
          app: app,
          error: details.exception,
          stackTrace: details.stack,
          reason: details.context?.toDescription() ?? 'FlutterError',
          fatal: true,
          flutterDetails: details,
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

  /// Mencatat log biasa / warning / error ke Crashlytics breadcrumb & RTDB (`telemetry/logs`).
  Future<void> recordLog({
    MatrixAppSource? app,
    required TelemetryLogLevel level,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, dynamic> extra = const {},
  }) async {
    final targetApp = app ?? activeApp;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final now = DateTime.now().millisecondsSinceEpoch;
    final formattedLine =
        '[${targetApp.key}][${level.name.toUpperCase()}] $message';
    final device = await DeviceInfoHelper.getDeviceInfo();

    // 1. Kirim breadcrumb / non-fatal ke Firebase Crashlytics
    await crashlyticsService.log(formattedLine);
    if (error != null && level.index >= TelemetryLogLevel.error.index) {
      await crashlyticsService.recordError(
        error,
        stackTrace,
        reason: message,
        fatal: false,
      );
    }

    // 2. Simpan ke RTDB (`telemetry/logs/<appKey>`)
    if (Firebase.apps.isEmpty) return;

    try {
      final ref = _logsRoot.child(targetApp.key).push();
      final record = TelemetryRecord(
        id: ref.key ?? now.toString(),
        appKey: targetApp.key,
        appLabel: targetApp.label,
        level: level.name,
        message: message,
        error: error?.toString(),
        stackTrace: stackTrace != null ? _trimStackTrace(stackTrace) : null,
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

  /// Mencatat crash / exception ke Firebase Crashlytics & RTDB (`telemetry/crashes`).
  Future<void> recordCrash({
    MatrixAppSource? app,
    required Object error,
    StackTrace? stackTrace,
    String? reason,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
    FlutterErrorDetails? flutterDetails,
  }) async {
    final targetApp = app ?? activeApp;
    final effectiveStack = stackTrace ?? StackTrace.current;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final now = DateTime.now().millisecondsSinceEpoch;
    final device = await DeviceInfoHelper.getDeviceInfo();

    // 1. Upload ke Firebase Crashlytics
    await crashlyticsService.setCustomKey('app_key', targetApp.key);
    await crashlyticsService.setCustomKey('app_label', targetApp.label);
    if (uid != null && uid.isNotEmpty) {
      await crashlyticsService.setUserIdentifier(uid);
    }

    if (flutterDetails != null) {
      await crashlyticsService.recordFlutterFatalError(flutterDetails);
    } else {
      await crashlyticsService.recordError(
        error,
        effectiveStack,
        reason: reason ?? 'Error di ${targetApp.label}',
        fatal: fatal,
      );
    }

    // 2. Upload ke RTDB (`telemetry/crashes/<appKey>`)
    if (Firebase.apps.isEmpty) return;

    try {
      final ref = _crashesRoot.child(targetApp.key).push();
      final record = TelemetryRecord(
        id: ref.key ?? now.toString(),
        appKey: targetApp.key,
        appLabel: targetApp.label,
        level:
            fatal ? TelemetryLogLevel.fatal.name : TelemetryLogLevel.error.name,
        message: reason ?? error.toString(),
        error: error.toString(),
        stackTrace: _trimStackTrace(effectiveStack),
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
    return _watchTelemetryRoot(_crashesRoot,
        filterApp: filterApp, limit: limit);
  }

  /// [Khusus Matrix Sphere] Stream log dari 1 aplikasi atau seluruh 5 aplikasi.
  Stream<List<TelemetryRecord>> watchLogs({
    MatrixAppSource? filterApp,
    int limit = 100,
  }) {
    return _watchTelemetryRoot(_logsRoot, filterApp: filterApp, limit: limit);
  }

  Stream<List<TelemetryRecord>> _watchTelemetryRoot(
    DatabaseReference root, {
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
        final query =
            root.child(app.key).orderByChild('timestamp').limitToLast(limit);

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
      if (!controller.isClosed) {
        await controller.close();
      }
    };

    return controller.stream;
  }
}
