enum MikrotikConnectionProtocol { api, apiSsl, rest }

class MikrotikRouterConfig {
  final String shopId;
  final String routerName;
  final String host;
  final int apiPort;
  final String username;
  final String passwordOrToken;
  final MikrotikConnectionProtocol protocol;
  final int syncIntervalSec;
  final bool autoSync;
  final bool verifyTls;
  final bool isEnabled;
  final String notes;
  final int? updatedAtMs;

  const MikrotikRouterConfig({
    required this.shopId,
    this.routerName = 'RB4011-Rumahonline',
    this.host = '192.168.88.1',
    this.apiPort = 8728,
    this.username = 'admin-matrix',
    this.passwordOrToken = '',
    this.protocol = MikrotikConnectionProtocol.api,
    this.syncIntervalSec = 15,
    this.autoSync = true,
    this.verifyTls = true,
    this.isEnabled = true,
    this.notes = '',
    this.updatedAtMs,
  });

  static String rtdbPathForShop(String shopId) {
    final clean = shopId.trim().isEmpty ? 'default-shop' : shopId.trim();
    return 'matrixsphere/shops/$clean/mikrotik/config';
  }

  String get rtdbPath => rtdbPathForShop(shopId);

  MikrotikRouterConfig copyWith({
    String? shopId,
    String? routerName,
    String? host,
    int? apiPort,
    String? username,
    String? passwordOrToken,
    MikrotikConnectionProtocol? protocol,
    int? syncIntervalSec,
    bool? autoSync,
    bool? verifyTls,
    bool? isEnabled,
    String? notes,
    int? updatedAtMs,
  }) {
    return MikrotikRouterConfig(
      shopId: shopId ?? this.shopId,
      routerName: routerName ?? this.routerName,
      host: host ?? this.host,
      apiPort: apiPort ?? this.apiPort,
      username: username ?? this.username,
      passwordOrToken: passwordOrToken ?? this.passwordOrToken,
      protocol: protocol ?? this.protocol,
      syncIntervalSec: syncIntervalSec ?? this.syncIntervalSec,
      autoSync: autoSync ?? this.autoSync,
      verifyTls: verifyTls ?? this.verifyTls,
      isEnabled: isEnabled ?? this.isEnabled,
      notes: notes ?? this.notes,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, Object?> toRtdbMap({bool includeSecret = false}) {
    return {
      'shopId': shopId.trim(),
      'routerName': routerName.trim(),
      'host': host.trim(),
      'apiPort': apiPort,
      'username': username.trim(),
      if (includeSecret) 'passwordOrToken': passwordOrToken,
      'protocol': protocol.name,
      'syncIntervalSec': syncIntervalSec,
      'autoSync': autoSync,
      'verifyTls': verifyTls,
      'isEnabled': isEnabled,
      'notes': notes.trim(),
      'updatedAtMs': updatedAtMs ?? DateTime.now().millisecondsSinceEpoch,
    };
  }

  factory MikrotikRouterConfig.fromRtdbMap(
    Map<dynamic, dynamic> map, {
    String? fallbackShopId,
  }) {
    final rawProto = (map['protocol'] ?? 'api').toString().toLowerCase();
    final protocol = switch (rawProto) {
      'apissl' || 'api-ssl' || 'api_ssl' => MikrotikConnectionProtocol.apiSsl,
      'rest' => MikrotikConnectionProtocol.rest,
      _ => MikrotikConnectionProtocol.api,
    };

    return MikrotikRouterConfig(
      shopId: (map['shopId'] ?? fallbackShopId ?? 'rumahonline-cianjur')
          .toString(),
      routerName: (map['routerName'] ?? 'RouterOS').toString(),
      host: (map['host'] ?? '192.168.88.1').toString(),
      apiPort: int.tryParse((map['apiPort'] ?? '8728').toString()) ?? 8728,
      username: (map['username'] ?? 'admin').toString(),
      passwordOrToken: (map['passwordOrToken'] ?? '').toString(),
      protocol: protocol,
      syncIntervalSec:
          int.tryParse((map['syncIntervalSec'] ?? '15').toString()) ?? 15,
      autoSync: map['autoSync'] != false,
      verifyTls: map['verifyTls'] != false,
      isEnabled: map['isEnabled'] != false,
      notes: (map['notes'] ?? '').toString(),
      updatedAtMs: int.tryParse((map['updatedAtMs'] ?? '').toString()),
    );
  }
}

const List<MikrotikRouterConfig> sampleRouterConfigs = [
  MikrotikRouterConfig(
    shopId: 'rumahonline-cianjur',
    routerName: 'CCR-Rumahonline-Core',
    host: '10.20.0.1',
    apiPort: 8729,
    username: 'matrix-sync',
    protocol: MikrotikConnectionProtocol.apiSsl,
    syncIntervalSec: 15,
    autoSync: true,
    verifyTls: true,
    notes: 'Gateway utama POP & hotspot',
  ),
  MikrotikRouterConfig(
    shopId: 'rajapolah-pump-node',
    routerName: 'hEX-Pump-Telemetry',
    host: '192.168.10.1',
    apiPort: 8728,
    username: 'telemetry-ro',
    protocol: MikrotikConnectionProtocol.api,
    syncIntervalSec: 30,
    autoSync: true,
    verifyTls: false,
    notes: 'Jalur LAN/RS485 kontrol pompa',
  ),
];
