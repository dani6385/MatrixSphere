import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class AnalyticsEventRecord {
  final String id;
  final String appKey;
  final String appLabel;
  final String eventName;
  final String uid;
  final Map<String, Object?> params;
  final int timestamp;

  const AnalyticsEventRecord({
    required this.id,
    required this.appKey,
    required this.appLabel,
    required this.eventName,
    required this.uid,
    this.params = const {},
    required this.timestamp,
  });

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

    return AnalyticsEventRecord(
      id: id,
      appKey: (map['appKey'] ?? 'unknown').toString(),
      appLabel: (map['appLabel'] ?? map['appKey'] ?? 'Unknown App').toString(),
      eventName: (map['eventName'] ?? '').toString(),
      uid: (map['uid'] ?? 'anonymous').toString(),
      params: normalizedParams,
      timestamp: int.tryParse(map['timestamp']?.toString() ?? '') ?? 0,
    );
  }
}

/// Layanan analitik terpusat:
/// - Mengirim event & user property ke Firebase Analytics
/// - Menyimpan event ke RTDB (`telemetry/analytics/<appKey>`) agar bisa dibaca aplikasi lain (mis. matrix_sphere)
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

  /// Mengatur identitas user & properti dasar di Firebase Analytics.
  Future<void> setUserContext({
    required String appKey,
    required String appLabel,
    String? uid,
    String? role,
  }) async {
    final resolvedUid = uid ?? _auth.currentUser?.uid;
    try {
      await _analytics?.setUserId(id: resolvedUid);
      await _analytics?.setDefaultEventParameters(<String, Object>{
        'app_key': appKey,
        'app_label': appLabel,
      });
      await _analytics?.setUserProperty(name: 'app_key', value: appKey);
      if (role != null && role.isNotEmpty) {
        await _analytics?.setUserProperty(name: 'user_role', value: role);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ANALYTICS] setUserContext failed: $e');
      }
    }
  }

  /// Mencatat event ke Firebase Analytics dan (opsional) ke RTDB.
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

    // 1. Upload ke Firebase Analytics (hanya menerima parameter String/num)
    try {
      final faParams = <String, Object>{
        'app_key': appKey,
        if (route != null && route.isNotEmpty) 'route': route,
        for (final entry in params.entries)
          if (entry.value != null &&
              (entry.value is String || entry.value is num))
            entry.key: entry.value!,
      };

      await _analytics?.logEvent(
        name: sanitizedName,
        parameters: faParams,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ANALYTICS] FirebaseAnalytics.logEvent failed: $e');
      }
    }

    // 2. Upload ke Realtime Database agar dapat dibaca real-time oleh matrix_sphere
    if (!writeToRtdb || Firebase.apps.isEmpty) return;

    try {
      final cleanParams = <String, Object?>{
        for (final entry in params.entries)
          if (entry.value != null) entry.key: entry.value,
      };

      final ref = _appAnalyticsRef(appKey).push();
      await ref.set(<String, Object?>{
        'appKey': appKey,
        'appLabel': appLabel,
        'eventName': sanitizedName,
        'uid': uid,
        if (route != null && route.isNotEmpty) 'route': route,
        'params': cleanParams,
        'timestamp': ServerValue.timestamp,
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ANALYTICS] RTDB write failed: $e');
      }
    }
  }

  /// Membaca stream event analitik dari satu aplikasi di RTDB (berguna di matrix_sphere).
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

  /// Firebase Analytics mengharuskan nama event huruf kecil, angka, dan underscore.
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