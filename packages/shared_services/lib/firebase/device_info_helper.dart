import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class DeviceInfoHelper {
  DeviceInfoHelper._();

  static final DeviceInfoPlugin _plugin = DeviceInfoPlugin();
  static Map<String, Object>? _cachedInfo;

  static Future<Map<String, Object>> getDeviceInfo({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedInfo != null) return _cachedInfo!;

    final Map<String, Object> info = <String, Object>{
      'platform': defaultTargetPlatform.name,
      'is_web': kIsWeb,
      'is_physical_device': true,
      'device_model': 'unknown',
      'os_version': 'unknown',
    };

    try {
      if (kIsWeb) {
        final webInfo = await _plugin.webBrowserInfo;
        info['platform'] = 'web';
        info['device_model'] = _trim(webInfo.browserName.name, 80);
        info['os_version'] = _trim(webInfo.platform ?? 'unknown', 80);
        final userAgent = webInfo.userAgent;
        if (userAgent != null && userAgent.trim().isNotEmpty) {
          info['user_agent'] = _trim(userAgent, 120);
        }
      } else {
        switch (defaultTargetPlatform) {
          case TargetPlatform.android:
            final android = await _plugin.androidInfo;
            info['platform'] = 'android';
            info['manufacturer'] = _trim(android.manufacturer, 60);
            info['device_model'] = _trim(android.model, 80);
            info['device_brand'] = _trim(android.brand, 60);
            info['os_version'] =
                'Android ${android.version.release} (SDK ${android.version.sdkInt})';
            info['is_physical_device'] = android.isPhysicalDevice;
            break;
          case TargetPlatform.iOS:
            final ios = await _plugin.iosInfo;
            info['platform'] = 'ios';
            info['manufacturer'] = 'Apple';
            info['device_model'] = _trim(ios.utsname.machine, 80);
            info['os_version'] = '${ios.systemName} ${ios.systemVersion}';
            info['is_physical_device'] = ios.isPhysicalDevice;
            break;
          default:
            break;
        }
      }
    } catch (_) {
      // Abaikan jika gagal membaca info perangkat
    }

    _cachedInfo = info;
    return info;
  }

  static String _trim(String value, int maxLen) {
    final cleaned = value.trim();
    if (cleaned.length <= maxLen) return cleaned;
    return cleaned.substring(0, maxLen);
  }
}
