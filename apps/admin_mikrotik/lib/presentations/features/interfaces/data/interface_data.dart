enum InterfaceTypeFilter { all, ether, wlan, vlan, sfp, pppoe }

enum InterfaceStateFilter { all, running, disabled }

enum InterfaceType { ether, wlan, vlan, sfp, pppoe, other }

class InterfaceData {
  final String id;
  final String name;
  final InterfaceType type;
  final String macAddress;
  final int mtu;
  final bool isRunning;
  final bool isDisabled;
  final bool isSlave;
  final String rxRate;
  final String txRate;
  final String rxBytes;
  final String txBytes;
  final String linkSpeed;
  final String comment;

  const InterfaceData({
    required this.id,
    required this.name,
    required this.type,
    this.macAddress = '00:00:00:00:00:00',
    this.mtu = 1500,
    this.isRunning = false,
    this.isDisabled = false,
    this.isSlave = false,
    this.rxRate = '0 bps',
    this.txRate = '0 bps',
    this.rxBytes = '0 B',
    this.txBytes = '0 B',
    this.linkSpeed = '-',
    this.comment = '',
  });

  InterfaceData copyWith({
    String? id,
    String? name,
    InterfaceType? type,
    String? macAddress,
    int? mtu,
    bool? isRunning,
    bool? isDisabled,
    bool? isSlave,
    String? rxRate,
    String? txRate,
    String? rxBytes,
    String? txBytes,
    String? linkSpeed,
    String? comment,
  }) {
    return InterfaceData(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      macAddress: macAddress ?? this.macAddress,
      mtu: mtu ?? this.mtu,
      isRunning: isRunning ?? this.isRunning,
      isDisabled: isDisabled ?? this.isDisabled,
      isSlave: isSlave ?? this.isSlave,
      rxRate: rxRate ?? this.rxRate,
      txRate: txRate ?? this.txRate,
      rxBytes: rxBytes ?? this.rxBytes,
      txBytes: txBytes ?? this.txBytes,
      linkSpeed: linkSpeed ?? this.linkSpeed,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'macAddress': macAddress,
      'mtu': mtu,
      'isRunning': isRunning,
      'isDisabled': isDisabled,
      'isSlave': isSlave,
      'rxRate': rxRate,
      'txRate': txRate,
      'rxBytes': rxBytes,
      'txBytes': txBytes,
      'linkSpeed': linkSpeed,
      'comment': comment,
    };
  }

  factory InterfaceData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    final rawType = (map['type'] ?? 'other').toString().toLowerCase();
    final type = switch (rawType) {
      'ether' => InterfaceType.ether,
      'wlan' => InterfaceType.wlan,
      'vlan' => InterfaceType.vlan,
      'sfp' => InterfaceType.sfp,
      'pppoe' => InterfaceType.pppoe,
      _ => InterfaceType.other,
    };

    return InterfaceData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      name: (map['name'] ?? 'unknown').toString(),
      type: type,
      macAddress: (map['macAddress'] ?? '00:00:00:00:00:00').toString(),
      mtu: int.tryParse((map['mtu'] ?? '1500').toString()) ?? 1500,
      isRunning: map['isRunning'] == true,
      isDisabled: map['isDisabled'] == true,
      isSlave: map['isSlave'] == true,
      rxRate: (map['rxRate'] ?? '0 bps').toString(),
      txRate: (map['txRate'] ?? '0 bps').toString(),
      rxBytes: (map['rxBytes'] ?? '0 B').toString(),
      txBytes: (map['txBytes'] ?? '0 B').toString(),
      linkSpeed: (map['linkSpeed'] ?? '-').toString(),
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<InterfaceData> sampleInterfaces = [
  InterfaceData(
    id: '*1',
    name: 'ether1-WAN-ISP',
    type: InterfaceType.ether,
    macAddress: '48:8F:5A:10:00:01',
    mtu: 1500,
    isRunning: true,
    rxRate: '142.4 Mbps',
    txRate: '48.1 Mbps',
    rxBytes: '184.2 GB',
    txBytes: '52.8 GB',
    linkSpeed: '1Gbps',
    comment: 'Uplink Fiber ISP',
  ),
  InterfaceData(
    id: '*2',
    name: 'ether2-LAN-OMADA',
    type: InterfaceType.ether,
    macAddress: '48:8F:5A:10:00:02',
    mtu: 1500,
    isRunning: true,
    isSlave: true,
    rxRate: '22.8 Mbps',
    txRate: '84.3 Mbps',
    rxBytes: '19.4 GB',
    txBytes: '98.2 GB',
    linkSpeed: '1Gbps',
    comment: 'Port ke Switch / AP Omada',
  ),
  InterfaceData(
    id: '*3',
    name: 'vlan10-HOTSPOT',
    type: InterfaceType.vlan,
    macAddress: '48:8F:5A:10:00:02',
    mtu: 1500,
    isRunning: true,
    rxRate: '18.5 Mbps',
    txRate: '51.2 Mbps',
    rxBytes: '12.6 GB',
    txBytes: '61.5 GB',
    linkSpeed: 'VLAN 10',
    comment: 'Segmen Voucher Hotspot',
  ),
  InterfaceData(
    id: '*4',
    name: 'sfp1-BACKUP',
    type: InterfaceType.sfp,
    macAddress: '48:8F:5A:10:00:05',
    mtu: 1500,
    isRunning: false,
    isDisabled: true,
    rxRate: '0 bps',
    txRate: '0 bps',
    rxBytes: '0 B',
    txBytes: '0 B',
    linkSpeed: 'No Link',
    comment: 'Cadangan fiber uplink',
  ),
];
