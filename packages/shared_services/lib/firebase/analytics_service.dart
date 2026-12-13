import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'app_telemetry_service.dart';
import 'device_info_helper.dart';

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

/// Layanan analitik terpusat:
/// - Mengunggah event, properti perangkat & user property ke Firebase Analytics
/// - Mengunggah event + info perangkat ke RTDB (`telemetry/analytics/<appKey>`)
class AnalyticsService {
  final FirebaseAnalytics? _analytics;
  final FirebaseDatabase _database;
  final FirebaseAuth _auth;

  AnalyticsService({
    FirebaseAnalytics? analytics,
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _analytics = analytics ?? _tryGetFirebaseAnalytics(),
        _database = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static FirebaseAnalytics? _tryGetFirebaseAnalytics() {
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  DatabaseReference _appAnalyticsRef(String appKey) =>
      _database.ref('telemetry/analytics/$appKey');

  /// Mengatur identitas user, properti perangkat & properti dasar di Firebase Analytics.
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
          name: 'device_platform', value: platform);
      await _analytics?.setUserProperty(name: 'device_model', value: model);
      if (role != null && role.isNotEmpty) {
        await _analytics?.setUserProperty(name: 'user_role', value: role);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ANALYTICS] setUserContext failed: $e');
      }
    }
  }

  /// Mencatat screen view ke Firebase Analytics & RTDB.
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

  /// Mencatat event ke Firebase Analytics dan RTDB beserta info perangkat.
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
    final effectiveRoute = route ?? AppTelemetryService.instance.currentRoute;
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
        _uploadToRtdb(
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
        debugPrint('[ANALYTICS] FirebaseAnalytics.logEvent failed: $e');
      }
    }
  }

  Future<void> _uploadToRtdb({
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
        debugPrint('[ANALYTICS] RTDB write failed: $e');
      }
    }
  }

  /// Membaca stream event analitik dari satu aplikasi di RTDB.
  Stream<List<AnalyticsEventRecord>> watchEventsByApp(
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

  Stream<List<AnalyticsEventRecord>> watchEvents({
    String? appKey,
    int limit = 100,
  }) {
    if (appKey != null && appKey.isNotEmpty && appKey != 'all') {
      return watchEventsByApp(appKey, limit: limit);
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
        final sub = watchEventsByApp(key, limit: limit).listen(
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

  /// Firebase Analytics mengharuskan nama event huruf kecil, angka, dan underscore (maks 40 karakter).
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
}

final analyticsService = AnalyticsService();
