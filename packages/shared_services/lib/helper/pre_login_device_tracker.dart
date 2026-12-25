import 'dart:async';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_services/services/unified_services.dart';

class PreLoginDeviceTracker {
  PreLoginDeviceTracker._();

  static final PreLoginDeviceTracker instance = PreLoginDeviceTracker._();

  static const String _installIdKey = 'matrix_prelogin_install_id_v1';

  String? _cachedInstallId;
  bool _linkedCurrentSession = false;

  String? get cachedInstallId => _cachedInstallId;

  Future<String> getOrCreateInstallId() async {
    if (_cachedInstallId != null && _cachedInstallId!.isNotEmpty) {
      return _cachedInstallId!;
    }

    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_installIdKey);
    if (existing != null && existing.trim().isNotEmpty) {
      _cachedInstallId = existing.trim();
      return _cachedInstallId!;
    }

    final generated = 'inst_${_generateUuidV4()}';
    await prefs.setString(_installIdKey, generated);
    _cachedInstallId = generated;
    return generated;
  }

  Future<void> attachPreLoginDeviceContext({
    MatrixAppSource app = MatrixAppSource.shopSphere,
  }) async {
    final installId = await getOrCreateInstallId();
    final device = await DeviceInfoHelper.getDeviceInfo();

    await UnifiedService.instance.setCustomKey('auth_state', 'guest');
    await UnifiedService.instance.setCustomKey('install_id', installId);
    await UnifiedService.instance.setCustomKey('app_key', app.key);

    for (final entry in device.entries) {
      final value = entry.value;
      if (value == null) continue;
      await UnifiedService.instance.setCustomKey(
        'device_${entry.key}',
        value.toString(),
      );
    }
  }

  /// Panggil saat authStateChanges mengeluarkan User agar installId tertaut ke UID.
  Future<void> linkUserOnLogin(
    User user, {
    MatrixAppSource app = MatrixAppSource.shopSphere,
  }) async {
    final installId = await getOrCreateInstallId();

    await UnifiedService.instance.bindUser(user.uid, app: app);
    await UnifiedService.instance.setCustomKey('auth_state', 'authenticated');
    await UnifiedService.instance.setCustomKey('install_id', installId);

    if (_linkedCurrentSession) return;
    _linkedCurrentSession = true;

    final device = await DeviceInfoHelper.getDeviceInfo();
    unawaited(
      UnifiedService.instance.recordLog(
        app: app,
        level: TelemetryLogLevel.info,
        message: 'anon_install_linked: install_id=$installId',
        extra: <String, Object?>{
          'event': 'anon_install_linked',
          'install_id': installId,
          'uid': user.uid,
          'platform': device['platform']?.toString() ?? 'unknown',
          'device_model': device['device_model']?.toString() ?? 'unknown',
        },
      ).catchError((_) {}),
    );
  }

  void resetSessionLinkFlag() {
    _linkedCurrentSession = false;
  }

  String _generateUuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    // Set version 4 (0100) dan variant RFC 4122 (10xx)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int start, int end) {
      final buffer = StringBuffer();
      for (var i = start; i < end; i++) {
        buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
      }
      return buffer.toString();
    }

    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  StreamSubscription<User?>? _authSub;

  Future<StreamSubscription<User?>> startListening({
    MatrixAppSource app = MatrixAppSource.shopSphere,
  }) async {
    await _authSub?.cancel();

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      await attachPreLoginDeviceContext(app: app);
    } else {
      await linkUserOnLogin(currentUser, app: app);
    }

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        resetSessionLinkFlag();
        unawaited(attachPreLoginDeviceContext(app: app));
      } else {
        unawaited(linkUserOnLogin(user, app: app));
      }
    });

    return _authSub!;
  }
}

class DeviceInfoHelper {
  DeviceInfoHelper._();

  static final DeviceInfoPlugin _plugin = DeviceInfoPlugin();

  static Future<Map<String, Object?>> getDeviceInfo() async {
    final map = <String, Object?>{
      'is_web': kIsWeb,
      'platform': defaultTargetPlatform.name,
    };

    try {
      if (kIsWeb) {
        final web = await _plugin.webBrowserInfo;
        map['browser_name'] = web.browserName.name;
        map['user_agent'] = web.userAgent;
        return map;
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = await _plugin.androidInfo;
          map['device_model'] = android.model;
          map['device_brand'] = android.brand;
          map['manufacturer'] = android.manufacturer;
          map['os_version'] =
              'Android ${android.version.release} (SDK ${android.version.sdkInt})';
          map['is_physical_device'] = android.isPhysicalDevice;
          break;
        case TargetPlatform.iOS:
          final ios = await _plugin.iosInfo;
          map['device_model'] = ios.utsname.machine;
          map['device_brand'] = 'apple';
          map['os_version'] = '${ios.systemName} ${ios.systemVersion}';
          map['is_physical_device'] = ios.isPhysicalDevice;
          break;
        default:
          break;
      }
    } catch (_) {
      // Abaikan jika gagal mengambil detail perangkat
    }

    return map;
  }
}
