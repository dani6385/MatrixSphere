import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'device_info_helper.dart';

/// Wrapper terpusat khusus untuk Firebase Crashlytics.
/// Global error handler (FlutterError & PlatformDispatcher) dikelola oleh AppTelemetryService.
class CrashlyticsService {
  final FirebaseCrashlytics? _crashlytics;
  final FirebaseAuth _auth;

  CrashlyticsService({
    FirebaseCrashlytics? crashlytics,
    FirebaseAuth? auth,
  })  : _crashlytics = crashlytics ?? _tryGetCrashlytics(),
        _auth = auth ?? FirebaseAuth.instance;

  static FirebaseCrashlytics? _tryGetCrashlytics() {
    if (kIsWeb) return null;
    try {
      return FirebaseCrashlytics.instance;
    } catch (_) {
      return null;
    }
  }

  bool get isSupported => !kIsWeb && _crashlytics != null;

  /// Mengaktifkan pengumpulan Crashlytics & mengikat metadata perangkat + UID.
  Future<void> configure({
    required String appKey,
    required String appLabel,
    bool enableInDebug = false,
  }) async {
    if (!isSupported) return;

    final bool shouldCollect = enableInDebug || !kDebugMode;
    try {
      await _crashlytics!.setCrashlyticsCollectionEnabled(shouldCollect);
    } catch (e) {
      _logDebug('setCrashlyticsCollectionEnabled failed: $e');
    }

    await setCustomKey('app_key', appKey);
    await setCustomKey('app_name', appKey);
    await setCustomKey('app_label', appLabel);
    await bindDeviceMetadata();

    final String? uid = _auth.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      await setUserIdentifier(uid);
    }
  }

  /// Mengikat metadata perangkat ke Crashlytics custom keys.
  Future<void> bindDeviceMetadata() async {
    if (!isSupported) return;
    final info = await DeviceInfoHelper.getDeviceInfo();
    for (final entry in info.entries) {
      await setCustomKey('device_${entry.key}', entry.value);
    }
  }

  /// Mengatur user identifier di Crashlytics (kirim string kosong saat logout).
  Future<void> setUserIdentifier(String uid) async {
    if (!isSupported) return;
    try {
      await _crashlytics!.setUserIdentifier(uid);
    } catch (e) {
      _logDebug('setUserIdentifier failed: $e');
    }
  }

  /// Mengatur custom key-value untuk diagnosa crash.
  Future<void> setCustomKey(String key, Object value) async {
    if (!isSupported) return;
    try {
      await _crashlytics!.setCustomKey(key, value);
    } catch (e) {
      _logDebug('setCustomKey($key) failed: $e');
    }
  }

  /// Menambahkan breadcrumb log ke laporan Crashlytics berikutnya.
  Future<void> log(String message) async {
    if (!isSupported) return;
    try {
      await _crashlytics!.log(message);
    } catch (e) {
      _logDebug('log failed: $e');
    }
  }

  /// Mencatat FlutterError fatal ke Firebase Crashlytics.
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {
    if (!isSupported) return;
    try {
      await _crashlytics!.recordFlutterFatalError(details);
    } catch (e) {
      _logDebug('recordFlutterFatalError failed: $e');
    }
  }

  /// Mencatat exception (fatal / non-fatal) ke Firebase Crashlytics.
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
    Iterable<Object> information = const [],
  }) async {
    _logDebug('recordError(${reason ?? error}): $error');
    if (!isSupported) return;

    try {
      await bindDeviceMetadata();
      await _crashlytics!.recordError(
        error,
        stack ?? StackTrace.current,
        reason: reason,
        fatal: fatal,
        information: information,
      );
    } catch (e) {
      _logDebug('Failed to send error to Crashlytics: $e');
    }
  }

  /// Memicu test crash (hanya untuk verifikasi staging/debug).
  void testCrash() {
    if (isSupported) {
      _crashlytics!.crash();
    }
  }

  void _logDebug(String message) {
    if (kDebugMode) {
      debugPrint('[CRASHLYTICS] $message');
    }
  }
}

final crashlyticsService = CrashlyticsService();
