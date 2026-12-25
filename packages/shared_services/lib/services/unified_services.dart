import 'dart:async';
import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_services/firebase/device_info_helper.dart';

enum MatrixAppSource {
  shopSphere('shop_sphere', 'Shop Sphere'),
  clientConnect('client_connect', 'Client Connect'),
  sellerSphere('seller_sphere', 'Seller Sphere'),
  adminMikrotik('admin_mikrotik', 'Admin Mikrotik'),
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

class AnalyticsEventRecord {
  final String id;
  final String appKey;
  final String appLabel;
  final String eventName;
  final String uid;
  final String? route;
  final Map<String, Object?> params;
  final Map<String, dynamic> device;
  final int timestamp;

  const AnalyticsEventRecord({
    required this.id,
    required this.appKey,
    required this.appLabel,
    required this.eventName,
    required this.uid,
    this.route,
    this.params = const {},
    this.device = const {},
    required this.timestamp,
  });

  String get platform =>
      (device['platform'] ?? params['device_platform'] ?? 'unknown').toString();

  String get deviceModel =>
      (device['device_model'] ?? params['device_model'] ?? 'unknown')
          .toString();

  DateTime get dateTime => timestamp > 0
      ? DateTime.fromMillisecondsSinceEpoch(timestamp)
      : DateTime.now();

  factory AnalyticsEventRecord.fromMap(String id, Map<dynamic, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);
    final rawParams = map['params'];
    final normalizedParams = <String, Object?>{};

    if (rawParams is Map) {
      rawParams.forEach((key, value) {
        normalizedParams[key.toString()] = value;
      });
    }

    final rawDevice = map['device'];
    final normalizedDevice = rawDevice is Map
        ? rawDevice.map((k, v) => MapEntry(k.toString(), v))
        : <String, dynamic>{};

    return AnalyticsEventRecord(
      id: id,
      appKey: (map['appKey'] ?? 'unknown').toString(),
      appLabel: (map['appLabel'] ?? map['appKey'] ?? 'Unknown App').toString(),
      eventName: (map['eventName'] ?? '').toString(),
      uid: (map['uid'] ?? 'anonymous').toString(),
      route: map['route']?.toString(),
      params: normalizedParams,
      device: normalizedDevice,
      timestamp: int.tryParse(map['timestamp']?.toString() ?? '') ?? 0,
    );
  }
}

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

  DateTime get timestamp => createdAt > 0
      ? DateTime.fromMillisecondsSinceEpoch(createdAt)
      : DateTime.now();

  factory CrashReportRecord.fromTelemetry(TelemetryRecord record) {
    return CrashReportRecord(
      id: record.id,
      appKey: record.appKey,
      appTitle: record.appLabel,
      packageName: record.extra['packageName']?.toString() ?? '',
      reason: record.message,
      message: record.error ?? record.message,
      stackTrace: record.stackTrace,
      fatal: record.level == TelemetryLogLevel.fatal.name,
      uid: record.uid,
      createdAt: record.timestamp,
    );
  }
}

/// Service terpadu untuk Crashlytics, RTDB Telemetry (crashes, logs, analytics),
/// serta Firebase Analytics lintas ekosistem Matrix Sphere.
class UnifiedService {
  UnifiedService._({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _analytics = analytics ?? _tryGetAnalytics(),
        _crashlytics = crashlytics ?? _tryGetCrashlytics(),
        _db = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static final UnifiedService instance = UnifiedService._();

  final FirebaseAnalytics? _analytics;
  final FirebaseCrashlytics? _crashlytics;
  final FirebaseDatabase _db;
  final FirebaseAuth _auth;

  MatrixAppSource? _currentApp;
  String? _currentRoute;

  MatrixAppSource get activeApp => _currentApp ?? MatrixAppSource.matrixSphere;
  String? get currentRoute => _currentRoute;
  bool get isCrashlyticsSupported => !kIsWeb && _crashlytics != null;

  DatabaseReference get _logsRoot => _db.ref('telemetry/logs');
  DatabaseReference get _crashesRoot => _db.ref('telemetry/crashes');
  DatabaseReference _appAnalyticsRef(String appKey) =>
      _db.ref('telemetry/analytics/$appKey');

  static FirebaseAnalytics? _tryGetAnalytics() {
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  static FirebaseCrashlytics? _tryGetCrashlytics() {
    if (kIsWeb) return null;
    try {
      return FirebaseCrashlytics.instance;
    } catch (_) {
      return null;
    }
  }

  String _trimStackTrace(StackTrace? stackTrace, {int maxLength = 3500}) {
    final raw = stackTrace?.toString() ?? '';
    if (raw.length <= maxLength) return raw;
    return raw.substring(0, maxLength);
  }

  String _sanitizeEventName(String raw) {
    final cleaned = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (cleaned.isEmpty) return 'custom_event';
    if (!RegExp(r'^[a-z]').hasMatch(cleaned)) {
      return 'evt_$cleaned';
    }
    return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
  }

  // ---------------------------------------------------------------------------
  // INISIALISASI & KONTEKS USER / ROUTE / DEVICE
  // ---------------------------------------------------------------------------

  Future<void> initializeForApp(
    MatrixAppSource app, {
    bool enableCrashlyticsInDebug = false,
  }) async {
    _currentApp = app;

    if (isCrashlyticsSupported) {
      final shouldCollect = enableCrashlyticsInDebug || !kDebugMode;
      try {
        await _crashlytics!.setCrashlyticsCollectionEnabled(shouldCollect);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[TELEMETRY] setCrashlyticsCollectionEnabled failed: $e');
        }
      }
      await setCustomKey('app_key', app.key);
      await setCustomKey('app_name', app.key);
      await setCustomKey('app_label', app.label);
      await bindDeviceMetadata();

      final uid = _auth.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        await setUserIdentifier(uid);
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

  void setCurrentRoute(String? route) {
    _currentRoute = route;
    unawaited(setCustomKey('current_route', route ?? ''));
  }

  Future<void> bindDeviceMetadata() async {
    if (!isCrashlyticsSupported) return;
    final info = await DeviceInfoHelper.getDeviceInfo();
    for (final entry in info.entries) {
      await setCustomKey('device_${entry.key}', entry.value);
    }
  }

  Future<void> setUserIdentifier(String uid) async {
    if (!isCrashlyticsSupported) return;
    try {
      await _crashlytics!.setUserIdentifier(uid);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TELEMETRY] setUserIdentifier failed: $e');
      }
    }
  }

  Future<void> setCustomKey(String key, Object value) async {
    if (!isCrashlyticsSupported) return;
    try {
      await _crashlytics!.setCustomKey(key, value);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TELEMETRY] setCustomKey($key) failed: $e');
      }
    }
  }

  Future<void> bindUser(String uid, {MatrixAppSource? app}) async {
    final targetApp = app ?? activeApp;
    await setUserIdentifier(uid);
    await setCustomKey('app_key', targetApp.key);
    await setCustomKey('app_name', targetApp.key);
    await setCustomKey('app_label', targetApp.label);
  }

  Future<void> setUserContext({
    required String appKey,
    required String appLabel,
    String? uid,
    String? role,
  }) async {
    final resolvedUid = uid ?? _auth.currentUser?.uid;
    final device = await DeviceInfoHelper.getDeviceInfo();
    final platform = device['platform']?.toString() ?? 'unknown';
    final model = device['device_model']?.toString() ?? 'unknown';

    try {
      await _analytics?.setUserId(id: resolvedUid);
      await _analytics?.setDefaultEventParameters(<String, Object>{
        'app_key': appKey,
        'app_label': appLabel,
        'device_platform': platform,
        'device_model': model,
      });
      await _analytics?.setUserProperty(name: 'app_key', value: appKey);
      await _analytics?.setUserProperty(
        name: 'device_platform',
        value: platform,
      );
      await _analytics?.setUserProperty(name: 'device_model', value: model);
      if (role != null && role.isNotEmpty) {
        await _analytics?.setUserProperty(name: 'user_role', value: role);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TELEMETRY] setUserContext failed: $e');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // LOGGING (LOG BIASA, WARNING, ERROR, EDIT / AUDIT LOG)
  // ---------------------------------------------------------------------------

  Future<void> _writeCrashlyticsBreadcrumb(String message) async {
    if (!isCrashlyticsSupported) return;
    try {
      await _crashlytics!.log(message);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TELEMETRY] Crashlytics log failed: $e');
      }
    }
  }

  Future<void> recordLog({
    MatrixAppSource? app,
    required TelemetryLogLevel level,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, dynamic> extra = const {},
  }) async {
    final targetApp = app ?? activeApp;
    final uid = _auth.currentUser?.uid;
    final now = DateTime.now().millisecondsSinceEpoch;
    final formattedLine =
        '[${targetApp.key}][${level.name.toUpperCase()}] $message';
    final device = await DeviceInfoHelper.getDeviceInfo();

    await _writeCrashlyticsBreadcrumb(formattedLine);

    if (error != null &&
        level.index >= TelemetryLogLevel.error.index &&
        isCrashlyticsSupported) {
      try {
        await bindDeviceMetadata();
        await _crashlytics!.recordError(
          error,
          stackTrace ?? StackTrace.current,
          reason: message,
          fatal: false,
        );
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[TELEMETRY] recordLog error upload failed: $e');
        }
      }
    }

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

  /// Helper khusus mencatat log error.
  Future<void> logError(
    MatrixAppSource appSource,
    String s, {
    MatrixAppSource? app,
    required String message,
    required Object error,
    StackTrace? stackTrace,
    Map<String, dynamic> extra = const {},
  }) {
    return recordLog(
      app: app,
      level: TelemetryLogLevel.error,
      message: message,
      error: error,
      stackTrace: stackTrace,
      extra: extra,
    );
  }

  /// Helper khusus mencatat log perubahan/edit data (misalnya edit produk, profil, status).
  Future<void> logEdit({
    MatrixAppSource? app,
    required String entity,
    required String targetId,
    String? summary,
    Map<String, dynamic> changes = const {},
  }) {
    final desc = summary ?? 'Edit $entity ($targetId)';
    return recordLog(
      app: app,
      level: TelemetryLogLevel.info,
      message: desc,
      extra: <String, dynamic>{
        'logType': 'edit',
        'entity': entity,
        'targetId': targetId,
        'changes': changes,
      },
    );
  }

  /// Mencatat navigasi ke rute yang tidak ditemukan / gagal dibuka.
  Future<void> logRouteNotFound({
    MatrixAppSource? app,
    required String failedPath,
    String? fromRoute,
    String? targetUid,
    Object? error,
    StackTrace? stackTrace,
    bool recordNonFatalCrash = false,
  }) async {
    final targetApp = app ?? activeApp;
    final resolvedFromRoute = (fromRoute != null && fromRoute.trim().isNotEmpty)
        ? fromRoute.trim()
        : (_currentRoute?.trim().isNotEmpty == true
            ? _currentRoute!.trim()
            : '-');
    final errObj = error ?? StateError('Route not found: $failedPath');
    final st = stackTrace ?? StackTrace.current;

    await recordLog(
      app: targetApp,
      level: TelemetryLogLevel.error,
      message:
          'Kesalahan navigasi ke $failedPath (dari: $resolvedFromRoute, targetUid: ${targetUid ?? '-'})',
      error: errObj,
      stackTrace: st,
      extra: <String, dynamic>{
        'logType': 'navigation_error',
        'failedPath': failedPath,
        'fromRoute': resolvedFromRoute,
        if (targetUid != null && targetUid.isNotEmpty) 'targetUid': targetUid,
      },
    );

    await logEvent(
      appKey: targetApp.key,
      appLabel: targetApp.label,
      eventName: 'navigation_route_not_found',
      route: failedPath,
      params: <String, Object?>{
        'failed_path': failedPath,
        'from_route': resolvedFromRoute,
        if (targetUid != null && targetUid.isNotEmpty) 'target_uid': targetUid,
      },
    );

    if (recordNonFatalCrash) {
      await recordCrash(
        app: targetApp,
        error: errObj,
        stackTrace: st,
        reason: 'GoRouter route not found: $failedPath',
        fatal: false,
        extra: <String, dynamic>{
          'failedPath': failedPath,
          'fromRoute': resolvedFromRoute,
          if (targetUid != null && targetUid.isNotEmpty) 'targetUid': targetUid,
        },
      );
    }
  }

  // ---------------------------------------------------------------------------
  // CRASH REPORTING (CRASHLYTICS + RTDB)
  // ---------------------------------------------------------------------------

  Future<void> recordCrash({
    MatrixAppSource? app,
    required Object error,
    StackTrace? stackTrace,
    String? reason,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
    FlutterErrorDetails? flutterDetails,
    Iterable<Object> information = const [],
  }) async {
    final targetApp = app ?? activeApp;
    final effectiveStack = stackTrace ?? StackTrace.current;
    final uid = _auth.currentUser?.uid;
    final now = DateTime.now().millisecondsSinceEpoch;
    final device = await DeviceInfoHelper.getDeviceInfo();

    if (isCrashlyticsSupported) {
      try {
        await setCustomKey('app_key', targetApp.key);
        await setCustomKey('app_name', targetApp.key);
        await setCustomKey('app_label', targetApp.label);
        if (uid != null && uid.isNotEmpty) {
          await setUserIdentifier(uid);
        }
        await bindDeviceMetadata();

        if (flutterDetails != null) {
          await _crashlytics!.recordFlutterFatalError(flutterDetails);
        } else {
          await _crashlytics!.recordError(
            error,
            effectiveStack,
            reason: reason ?? 'Error di ${targetApp.label}',
            fatal: fatal,
            information: information,
          );
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[TELEMETRY] Crashlytics recordCrash failed: $e');
        }
      }
    }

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

  void testCrash() {
    if (isCrashlyticsSupported) {
      _crashlytics!.crash();
    }
  }

  // ---------------------------------------------------------------------------
  // ANALYTICS (FIREBASE ANALYTICS + RTDB)
  // ---------------------------------------------------------------------------

  Future<void> logScreenView({
    required String appKey,
    required String appLabel,
    required String screenName,
    String? screenClass,
  }) async {
    try {
      await _analytics?.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
      );
    } catch (_) {}

    await logEvent(
      appKey: appKey,
      appLabel: appLabel,
      eventName: 'screen_view',
      route: screenName,
      params: <String, Object?>{
        'screen_name': screenName,
        if (screenClass != null) 'screen_class': screenClass,
      },
    );
  }

  Future<void> logEvent({
    required String appKey,
    required String appLabel,
    required String eventName,
    Map<String, Object?> params = const {},
    String? route,
    bool writeToRtdb = true,
  }) async {
    final uid = _auth.currentUser?.uid ?? 'anonymous';
    final sanitizedName = _sanitizeEventName(eventName);
    final effectiveRoute = route ?? _currentRoute;
    final device = await DeviceInfoHelper.getDeviceInfo();
    final platform = device['platform']?.toString() ?? 'unknown';
    final model = device['device_model']?.toString() ?? 'unknown';

    await Future.wait(<Future<void>>[
      _uploadToFirebaseAnalytics(
        appKey: appKey,
        eventName: sanitizedName,
        platform: platform,
        model: model,
        route: effectiveRoute,
        params: params,
      ),
      if (writeToRtdb)
        _uploadAnalyticsToRtdb(
          appKey: appKey,
          appLabel: appLabel,
          eventName: sanitizedName,
          uid: uid,
          route: effectiveRoute,
          device: device,
          params: params,
        ),
    ]);
  }

  Future<void> _uploadToFirebaseAnalytics({
    required String appKey,
    required String eventName,
    required String platform,
    required String model,
    String? route,
    required Map<String, Object?> params,
  }) async {
    if (_analytics == null) return;
    try {
      final faParams = <String, Object>{
        'app_key': appKey,
        'device_platform': platform,
        'device_model': model,
        if (route != null && route.isNotEmpty) 'route': route,
      };

      for (final entry in params.entries) {
        final value = entry.value;
        if (value == null) continue;
        if (value is String || value is num) {
          faParams[entry.key] = value;
        } else if (value is bool) {
          faParams[entry.key] = value ? 1 : 0;
        } else {
          faParams[entry.key] = value.toString();
        }
      }

      await _analytics.logEvent(
        name: eventName,
        parameters: faParams,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TELEMETRY] FirebaseAnalytics.logEvent failed: $e');
      }
    }
  }

  Future<void> _uploadAnalyticsToRtdb({
    required String appKey,
    required String appLabel,
    required String eventName,
    required String uid,
    String? route,
    required Map<String, dynamic> device,
    required Map<String, Object?> params,
  }) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final cleanParams = <String, Object?>{
        for (final entry in params.entries)
          if (entry.value != null) entry.key: entry.value,
      };

      final ref = _appAnalyticsRef(appKey).push();
      await ref.set(<String, Object?>{
        'appKey': appKey,
        'appLabel': appLabel,
        'eventName': eventName,
        'uid': uid,
        if (route != null && route.isNotEmpty) 'route': route,
        'device': device,
        'params': cleanParams,
        'timestamp': ServerValue.timestamp,
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[TELEMETRY] Analytics RTDB write failed: $e');
      }
    }
  }
  // ---------------------------------------------------------------------------
  // EXPORT TELEMETRI
  // ---------------------------------------------------------------------------

  Future<String> exportTelemetryJson({
    MatrixAppSource? app,
    String? screen,
    String? uid,
    int limit = 30,
  }) async {
    final targetApp = app ?? activeApp;
    final resolvedUid = uid ?? _auth.currentUser?.uid;
    final logs = await watchLogs(filterApp: targetApp, limit: limit).first;

    final payload = <String, dynamic>{
      if (screen != null && screen.isNotEmpty) 'screen': screen,
      'appKey': targetApp.key,
      'appLabel': targetApp.label,
      'uid': resolvedUid,
      'exportedAt': DateTime.now().toIso8601String(),
      'logs': logs.map((e) => e.toMap()).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Menyiapkan payload telemetri dan mengeksekusi *share handler* dari app
  /// (misalnya `share_plus` + `path_provider` di `matrix_sphere`), sehingga
  /// `shared_services` tetap bebas dari ketergantungan UI/platform spesifik.
  Future<String> shareTelemetryExport({
    MatrixAppSource? app,
    String? screen,
    String? uid,
    int limit = 30,
    String? fileName,
    String? subject,
    required Future<void> Function(
      String fileName,
      String content,
      String mimeType,
      String subject,
    ) onShare,
  }) async {
    final targetApp = app ?? activeApp;
    final jsonContent = await exportTelemetryJson(
      app: targetApp,
      screen: screen,
      uid: uid,
      limit: limit,
    );

    final timestamp =
        DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final resolvedName =
        fileName ?? 'telemetry_${targetApp.key}_$timestamp.json';
    final resolvedSubject = subject ?? 'Export Telemetri ${targetApp.label}';

    await onShare(
        resolvedName, jsonContent, 'application/json', resolvedSubject);
    return resolvedName;
  }

  // ---------------------------------------------------------------------------
  // STREAMS & KELOLA DATA RTDB
  // ---------------------------------------------------------------------------

  Future<void> deleteRecord({
    required String appKey,
    required String recordId,
    bool isLog = false,
  }) async {
    final root = isLog ? _logsRoot : _crashesRoot;
    await root.child(appKey).child(recordId).remove();
  }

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

  Stream<List<TelemetryRecord>> watchCrashes({
    MatrixAppSource? filterApp,
    int limit = 100,
  }) {
    return _watchTelemetryRoot(
      _crashesRoot,
      filterApp: filterApp,
      limit: limit,
    );
  }

  Stream<List<TelemetryRecord>> watchLogs({
    MatrixAppSource? filterApp,
    int limit = 100,
  }) {
    return _watchTelemetryRoot(
      _logsRoot,
      filterApp: filterApp,
      limit: limit,
    );
  }

  Stream<List<AnalyticsEventRecord>> watchAnalyticsEventsByApp(
    String appKey, {
    int limit = 100,
  }) {
    return _appAnalyticsRef(appKey)
        .orderByChild('timestamp')
        .limitToLast(limit)
        .onValue
        .map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return <AnalyticsEventRecord>[];

      final records = <AnalyticsEventRecord>[];
      raw.forEach((key, value) {
        if (value is Map) {
          records.add(AnalyticsEventRecord.fromMap(key.toString(), value));
        }
      });

      records.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return records;
    });
  }

  Stream<List<AnalyticsEventRecord>> watchAnalyticsEvents({
    String? appKey,
    int limit = 100,
  }) {
    if (appKey != null && appKey.isNotEmpty && appKey != 'all') {
      return watchAnalyticsEventsByApp(appKey, limit: limit);
    }

    final targets = MatrixAppSource.values.map((e) => e.key).toList();
    final controller = StreamController<List<AnalyticsEventRecord>>.broadcast();
    final Map<String, List<AnalyticsEventRecord>> latestByApp = {
      for (final key in targets) key: <AnalyticsEventRecord>[],
    };
    final List<StreamSubscription<List<AnalyticsEventRecord>>> subs = [];

    void emitMerged() {
      if (controller.isClosed) return;
      final combined = <AnalyticsEventRecord>[];
      for (final list in latestByApp.values) {
        combined.addAll(list);
      }
      combined.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      controller.add(combined.take(limit).toList());
    }

    controller.onListen = () {
      for (final key in targets) {
        final sub = watchAnalyticsEventsByApp(key, limit: limit).listen(
          (list) {
            latestByApp[key] = list;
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

extension UnifiedServiceAuthExtension on UnifiedService {
  Future<Map<String, dynamic>?> readUserByShopUid(String shopUid) async {
    final normalizedUid = shopUid.trim();
    if (normalizedUid.isEmpty) return null;
    if (Firebase.apps.isEmpty) return null;

    final snapshot =
        await FirebaseDatabase.instance.ref('users/$normalizedUid').get();
    if (!snapshot.exists || snapshot.value == null) return null;

    final raw = snapshot.value;
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return null;
  }
}

final telemetryService = UnifiedService.instance;

/// Fungsi kompatibilitas untuk memanggil pelaporan error/crash lintas modul.
Future<void> reportAppError({
  required String appKey,
  required String appTitle,
  required String packageName,
  required Object error,
  StackTrace? stackTrace,
  required String reason,
  bool fatal = false,
  Iterable<Object> information = const [],
}) {
  return telemetryService.recordCrash(
    app: MatrixAppSource.fromKey(appKey),
    error: error,
    stackTrace: stackTrace,
    reason: reason,
    fatal: fatal,
    information: information,
    extra: <String, dynamic>{
      'appTitle': appTitle,
      'packageName': packageName,
    },
  );
}
