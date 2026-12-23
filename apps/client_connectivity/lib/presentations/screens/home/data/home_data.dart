enum MikrotikConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

class MikrotikNetworkInfo {
  const MikrotikNetworkInfo({
    required this.ssid,
    required this.routerName,
    required this.routerIp,
    this.macAddress = '-',
    this.ipAddress = '-',
    this.uptime = '00:00:00',
    this.downloadMbps = 0.0,
    this.uploadMbps = 0.0,
    this.signalDbm = -60,
    this.quotaUsedMb = 0,
    this.quotaLimitMb = 0,
    this.state = MikrotikConnectionState.disconnected,
    this.voucherCode,
  });

  final String ssid;
  final String routerName;
  final String routerIp;
  final String macAddress;
  final String ipAddress;
  final String uptime;
  final double downloadMbps;
  final double uploadMbps;
  final int signalDbm;
  final int quotaUsedMb;
  final int quotaLimitMb;
  final MikrotikConnectionState state;
  final String? voucherCode;

  bool get isConnected => state == MikrotikConnectionState.connected;
  bool get isConnecting => state == MikrotikConnectionState.connecting;

  double get quotaProgress {
    if (quotaLimitMb <= 0) return 0.0;
    final ratio = quotaUsedMb / quotaLimitMb;
    return ratio.clamp(0.0, 1.0);
  }
}

class RouterDrawerProfile {
  const RouterDrawerProfile({
    required this.hotspotName,
    required this.routerModel,
    this.bannerUrl,
    this.logoUrl,
    this.bannerAsset,
    this.logoAsset,
    this.isOnline = true,
  });

  final String hotspotName;
  final String routerModel;
  final String? bannerUrl;
  final String? logoUrl;
  final String? bannerAsset;
  final String? logoAsset;
  final bool isOnline;
}

class ClientUserProfile {
  const ClientUserProfile({
    required this.fullName,
    required this.username,
    this.packageName = 'Reguler',
    this.bannerUrl,
    this.avatarUrl,
    this.bannerAsset,
    this.avatarAsset,
  });

  final String fullName;
  final String username;
  final String packageName;
  final String? bannerUrl;
  final String? avatarUrl;
  final String? bannerAsset;
  final String? avatarAsset;
}

/// Contoh data awal (bisa diganti dengan stream dari unifiedService / API MikroTik)
class HomeDummyData {
  static const networkInfo = MikrotikNetworkInfo(
    ssid: 'RumahOnline-Hotspot',
    routerName: 'MikroTik-RB750Gr3',
    routerIp: '192.168.88.1',
    macAddress: '48:A9:8A:12:34:56',
    ipAddress: '192.168.88.24',
    uptime: '02:14:35',
    downloadMbps: 18.4,
    uploadMbps: 6.2,
    signalDbm: -54,
    quotaUsedMb: 1250,
    quotaLimitMb: 5000,
    state: MikrotikConnectionState.connected,
    voucherCode: 'RO-2026-AX',
  );

  static const routerProfile = RouterDrawerProfile(
    hotspotName: 'RumahOnline Wi-Fi',
    routerModel: 'MikroTik RouterOS • Hotspot',
    isOnline: true,
  );

  static const userProfile = ClientUserProfile(
    fullName: 'Dani Nurjaman',
    username: 'dani.client',
    packageName: 'Paket Bulanan 20 Mbps',
  );
}
