enum BridgeFilter { all, running, vlanFiltered, disabled }

class BridgeData {
  final String id;
  final String name;
  final String macAddress;
  final int mtu;
  final String protocolMode; // none, stp, rstp, mstp
  final bool vlanFiltering;
  final int pvid;
  final List<String> ports;
  final bool isRunning;
  final bool isDisabled;
  final String rxRate;
  final String txRate;
  final String rxBytes;
  final String txBytes;
  final String comment;

  const BridgeData({
    required this.id,
    required this.name,
    this.macAddress = '00:00:00:00:00:00',
    this.mtu = 1500,
    this.protocolMode = 'rstp',
    this.vlanFiltering = false,
    this.pvid = 1,
    this.ports = const [],
    this.isRunning = false,
    this.isDisabled = false,
    this.rxRate = '0 bps',
    this.txRate = '0 bps',
    this.rxBytes = '0 B',
    this.txBytes = '0 B',
    this.comment = '',
  });

  BridgeData copyWith({
    String? id,
    String? name,
    String? macAddress,
    int? mtu,
    String? protocolMode,
    bool? vlanFiltering,
    int? pvid,
    List<String>? ports,
    bool? isRunning,
    bool? isDisabled,
    String? rxRate,
    String? txRate,
    String? rxBytes,
    String? txBytes,
    String? comment,
  }) {
    return BridgeData(
      id: id ?? this.id,
      name: name ?? this.name,
      macAddress: macAddress ?? this.macAddress,
      mtu: mtu ?? this.mtu,
      protocolMode: protocolMode ?? this.protocolMode,
      vlanFiltering: vlanFiltering ?? this.vlanFiltering,
      pvid: pvid ?? this.pvid,
      ports: ports ?? this.ports,
      isRunning: isRunning ?? this.isRunning,
      isDisabled: isDisabled ?? this.isDisabled,
      rxRate: rxRate ?? this.rxRate,
      txRate: txRate ?? this.txRate,
      rxBytes: rxBytes ?? this.rxBytes,
      txBytes: txBytes ?? this.txBytes,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'macAddress': macAddress,
      'mtu': mtu,
      'protocolMode': protocolMode,
      'vlanFiltering': vlanFiltering,
      'pvid': pvid,
      'ports': ports,
      'isRunning': isRunning,
      'isDisabled': isDisabled,
      'rxRate': rxRate,
      'txRate': txRate,
      'rxBytes': rxBytes,
      'txBytes': txBytes,
      'comment': comment,
    };
  }

  factory BridgeData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    final rawPorts = map['ports'];
    final ports = rawPorts is List
        ? rawPorts.map((e) => e.toString()).toList()
        : <String>[];

    return BridgeData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      name: (map['name'] ?? 'bridge').toString(),
      macAddress: (map['macAddress'] ?? '00:00:00:00:00:00').toString(),
      mtu: int.tryParse((map['mtu'] ?? '1500').toString()) ?? 1500,
      protocolMode: (map['protocolMode'] ?? 'rstp').toString(),
      vlanFiltering: map['vlanFiltering'] == true,
      pvid: int.tryParse((map['pvid'] ?? '1').toString()) ?? 1,
      ports: ports,
      isRunning: map['isRunning'] == true,
      isDisabled: map['isDisabled'] == true,
      rxRate: (map['rxRate'] ?? '0 bps').toString(),
      txRate: (map['txRate'] ?? '0 bps').toString(),
      rxBytes: (map['rxBytes'] ?? '0 B').toString(),
      txBytes: (map['txBytes'] ?? '0 B').toString(),
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<BridgeData> sampleBridges = [
  BridgeData(
    id: '*1',
    name: 'bridge1-LAN',
    macAddress: '48:8F:5A:10:00:02',
    mtu: 1500,
    protocolMode: 'rstp',
    vlanFiltering: true,
    pvid: 1,
    ports: ['ether2-LAN-OMADA', 'ether3-CCTV', 'vlan10-HOTSPOT'],
    isRunning: true,
    rxRate: '46.2 Mbps',
    txRate: '138.9 Mbps',
    rxBytes: '49.1 GB',
    txBytes: '176.4 GB',
    comment: 'Bridge utama Rumahonline',
  ),
  BridgeData(
    id: '*2',
    name: 'bridge2-IOT-PUMP',
    macAddress: '48:8F:5A:10:00:12',
    mtu: 1500,
    protocolMode: 'rstp',
    vlanFiltering: false,
    pvid: 20,
    ports: ['ether4-RS485-GW'],
    isRunning: true,
    rxRate: '1.1 Mbps',
    txRate: '2.4 Mbps',
    rxBytes: '1.8 GB',
    txBytes: '3.2 GB',
    comment: 'Segmen kontrol & telemetri',
  ),
  BridgeData(
    id: '*3',
    name: 'bridge3-LAB',
    macAddress: '48:8F:5A:10:00:22',
    mtu: 1500,
    protocolMode: 'none',
    vlanFiltering: false,
    pvid: 1,
    ports: [],
    isRunning: false,
    isDisabled: true,
    rxRate: '0 bps',
    txRate: '0 bps',
    rxBytes: '0 B',
    txBytes: '0 B',
    comment: 'Bridge pengujian nonaktif',
  ),
];
