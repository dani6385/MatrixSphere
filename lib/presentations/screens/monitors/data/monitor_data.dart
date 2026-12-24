import 'package:flutter/material.dart';

enum MonitorMode { crashes, logs, analytics }

enum MonitorSeverity { info, warning, error, fatal }

@immutable
class MonitorAppOption {
  final String key;
  final String label;

  const MonitorAppOption({required this.key, required this.label});
}

@immutable
class MonitorTelemetryItem {
  final String id;
  final String appKey;
  final String appLabel;
  final MonitorSeverity severity;
  final String message;
  final String? error;
  final String? uid;
  final String? route;
  final String platform;
  final String deviceModel;
  final String osVersion;
  final DateTime timestamp;
  final String? stackTrace;

  const MonitorTelemetryItem({
    required this.id,
    required this.appKey,
    required this.appLabel,
    required this.severity,
    required this.message,
    this.error,
    this.route,
    this.uid,
    required this.platform,
    required this.deviceModel,
    required this.osVersion,
    required this.timestamp,
    this.stackTrace,
  });

  MonitorTelemetryItem copyWith({
    String? id,
    String? appKey,
    String? appLabel,
    MonitorSeverity? severity,
    String? message,
    String? error,
    String? route,
    String? uid,
    String? platform,
    String? deviceModel,
    String? osVersion,
    DateTime? timestamp,
    String? stackTrace,
  }) {
    return MonitorTelemetryItem(
      id: id ?? this.id,
      appKey: appKey ?? this.appKey,
      appLabel: appLabel ?? this.appLabel,
      severity: severity ?? this.severity,
      message: message ?? this.message,
      error: error ?? this.error,
      route: route ?? this.route,
      uid: uid ?? this.uid,
      platform: platform ?? this.platform,
      deviceModel: deviceModel ?? this.deviceModel,
      osVersion: osVersion ?? this.osVersion,
      timestamp: timestamp ?? this.timestamp,
      stackTrace: stackTrace ?? this.stackTrace,
    );
  }
}

@immutable
class MonitorAnalyticsItem {
  final String id;
  final String appKey;
  final String appLabel;
  final String eventName;
  final String uid;
  final String? route;
  final String platform;
  final String deviceModel;
  final DateTime timestamp;
  final Map<String, dynamic> params;

  const MonitorAnalyticsItem({
    required this.id,
    required this.appKey,
    required this.appLabel,
    required this.eventName,
    required this.uid,
    this.route,
    required this.platform,
    required this.deviceModel,
    required this.timestamp,
    this.params = const {},
  });
}

@immutable
class MonitorCompanyDrawerData {
  final String name;
  final String tagline;
  final String bannerUrl;
  final String photoUrl;

  const MonitorCompanyDrawerData({
    required this.name,
    required this.tagline,
    required this.bannerUrl,
    required this.photoUrl,
  });
}

@immutable
class MonitorUserDrawerData {
  final String name;
  final String divisionLabel;
  final String email;
  final String bannerUrl;
  final String photoUrl;
  final bool canDeleteTelemetry;

  const MonitorUserDrawerData({
    required this.name,
    required this.divisionLabel,
    required this.email,
    required this.bannerUrl,
    required this.photoUrl,
    this.canDeleteTelemetry = true,
  });
}

abstract final class MonitorSeed {
  static const List<MonitorAppOption> appFilters = [
    MonitorAppOption(key: 'all', label: 'Semua'),
    MonitorAppOption(key: 'shop_sphere', label: 'Shop Sphere'),
    MonitorAppOption(key: 'seller_sphere', label: 'Seller Sphere'),
    MonitorAppOption(key: 'admin_mikrotik', label: 'Admin Mikrotik'),
    MonitorAppOption(key: 'client_connect', label: 'Client Connect'),
    MonitorAppOption(key: 'matrix_sphere', label: 'Matrix Sphere'),
  ];

  static const List<String> platformFilters = ['all', 'android', 'ios', 'web'];

  static const companyDrawer = MonitorCompanyDrawerData(
    name: 'Matrix Sphere',
    tagline: 'Cross-App Telemetry & NOC Monitor',
    bannerUrl:
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=1200',
    photoUrl: 'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  );

  static const userDrawer = MonitorUserDrawerData(
    name: 'Dani Nurjaman',
    divisionLabel: 'IT & Infrastruktur',
    email: 'dani@matrixsphere.local',
    bannerUrl:
        'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200',
    photoUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
    canDeleteTelemetry: true,
  );

  static List<MonitorTelemetryItem> crashes() {
    final now = DateTime.now();
    return [
      MonitorTelemetryItem(
        id: 'CR-001',
        appKey: 'matrix_sphere',
        appLabel: 'Matrix Sphere',
        severity: MonitorSeverity.fatal,
        message: "type 'Future<Object?>' is not a subtype of type 'Widget'",
        error: 'TypeError in _allModules',
        route: '/home',
        uid: 'bR22ZYFa6aNQrFOFPx4Gb1cBxXm2',
        platform: 'android',
        deviceModel: 'SM-A226B',
        osVersion: 'Android 13 (SDK 33)',
        timestamp: now.subtract(const Duration(minutes: 18)),
        stackTrace: '#0 _HomeScreenState._allModules.<anonymous closure>',
      ),
      MonitorTelemetryItem(
        id: 'CR-002',
        appKey: 'seller_sphere',
        appLabel: 'Seller Sphere',
        severity: MonitorSeverity.error,
        message: 'RTMP ingest reconnect timeout after 3 retries',
        error: 'SocketException',
        route: '/streaming',
        uid: 'sL91XKTa2mNQrFOFPx4Gb1cBxXm9',
        platform: 'android',
        deviceModel: 'Redmi Note 12',
        osVersion: 'Android 14',
        timestamp: now.subtract(const Duration(hours: 2)),
        stackTrace: '#0 SellerStreamController._reconnect',
      ),
      MonitorTelemetryItem(
        id: 'CR-003',
        appKey: 'shop_sphere',
        appLabel: 'Shop Sphere',
        severity: MonitorSeverity.error,
        message: 'Null check operator used on a null value saat checkout',
        error: 'NoSuchMethodError',
        route: '/checkout',
        uid: 'uP44MNQa8xNQrFOFPx4Gb1cBxXm4',
        platform: 'web',
        deviceModel: 'Chrome 131',
        osVersion: 'Windows 11',
        timestamp: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }

  static List<MonitorTelemetryItem> logs() {
    final now = DateTime.now();
    return [
      MonitorTelemetryItem(
        id: 'LG-001',
        appKey: 'matrix_sphere',
        appLabel: 'Matrix Sphere',
        severity: MonitorSeverity.error,
        message: 'Kesalahan navigasi ke /monitor (Route not found)',
        route: '/monitor',
        uid: 'bR22ZYFa6aNQrFOFPx4Gb1cBxXm2',
        platform: 'android',
        deviceModel: 'SM-A226B',
        osVersion: 'Android 13 (SDK 33)',
        timestamp: now.subtract(const Duration(minutes: 19)),
      ),
      MonitorTelemetryItem(
        id: 'LG-002',
        appKey: 'admin_mikrotik',
        appLabel: 'Admin Mikrotik',
        severity: MonitorSeverity.warning,
        message: 'PPPoE pool lease latency > 180ms pada ether2',
        route: '/admin-mikrotik',
        uid: 'nC10ZQWa1zNQrFOFPx4Gb1cBxXm1',
        platform: 'ios',
        deviceModel: 'iPhone 14',
        osVersion: 'iOS 18.2',
        timestamp: now.subtract(const Duration(hours: 3)),
      ),
      MonitorTelemetryItem(
        id: 'LG-003',
        appKey: 'client_connect',
        appLabel: 'Client Connect',
        severity: MonitorSeverity.info,
        message: 'Sinkronisasi status pelanggan selesai tanpa error',
        route: '/clients',
        uid: 'kV77RRPa5yNQrFOFPx4Gb1cBxXm7',
        platform: 'android',
        deviceModel: 'SM-A226B',
        osVersion: 'Android 13 (SDK 33)',
        timestamp: now.subtract(const Duration(hours: 7)),
      ),
    ];
  }

  static List<MonitorAnalyticsItem> analytics() {
    final now = DateTime.now();
    return [
      MonitorAnalyticsItem(
        id: 'AN-001',
        appKey: 'matrix_sphere',
        appLabel: 'Matrix Sphere',
        eventName: 'screen_view_monitors',
        uid: 'bR22ZYFa6aNQrFOFPx4Gb1cBxXm2',
        platform: 'android',
        deviceModel: 'SM-A226B',
        timestamp: now.subtract(const Duration(minutes: 12)),
        params: {'mode': 'crashes', 'source': 'mock_hardcoded'},
      ),
      MonitorAnalyticsItem(
        id: 'AN-002',
        appKey: 'shop_sphere',
        appLabel: 'Shop Sphere',
        eventName: 'order_created',
        uid: 'uP44MNQa8xNQrFOFPx4Gb1cBxXm4',
        platform: 'web',
        deviceModel: 'Chrome 131',
        timestamp: now.subtract(const Duration(hours: 1)),
        params: {'currency': 'IDR', 'items': 3},
      ),
      MonitorAnalyticsItem(
        id: 'AN-003',
        appKey: 'seller_sphere',
        appLabel: 'Seller Sphere',
        eventName: 'live_session_started',
        uid: 'sL91XKTa2mNQrFOFPx4Gb1cBxXm9',
        platform: 'android',
        deviceModel: 'Redmi Note 12',
        timestamp: now.subtract(const Duration(hours: 4)),
        params: {'protocol': 'rtmp', 'quality': '1080p'},
      ),
    ];
  }
}
