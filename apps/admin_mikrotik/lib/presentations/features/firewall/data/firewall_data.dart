enum FirewallTableFilter { all, filter, nat, mangle, raw }

enum FirewallStatusFilter { all, enabled, disabled }

enum FirewallTable { filter, nat, mangle, raw }

class FirewallData {
  final String id;
  final FirewallTable table;
  final String chain; // input, forward, output, srcnat, dstnat, prerouting, postrouting
  final String action; // accept, drop, reject, masquerade, dst-nat, fasttrack-connection
  final String protocol; // tcp, udp, icmp, any
  final String srcAddress;
  final String dstAddress;
  final String dstPort;
  final String inInterface;
  final String outInterface;
  final String bytes;
  final String packets;
  final bool isDisabled;
  final bool isDynamic;
  final String comment;

  const FirewallData({
    required this.id,
    required this.table,
    required this.chain,
    required this.action,
    this.protocol = 'any',
    this.srcAddress = 'any',
    this.dstAddress = 'any',
    this.dstPort = '',
    this.inInterface = '',
    this.outInterface = '',
    this.bytes = '0 B',
    this.packets = '0',
    this.isDisabled = false,
    this.isDynamic = false,
    this.comment = '',
  });

  FirewallData copyWith({
    String? id,
    FirewallTable? table,
    String? chain,
    String? action,
    String? protocol,
    String? srcAddress,
    String? dstAddress,
    String? dstPort,
    String? inInterface,
    String? outInterface,
    String? bytes,
    String? packets,
    bool? isDisabled,
    bool? isDynamic,
    String? comment,
  }) {
    return FirewallData(
      id: id ?? this.id,
      table: table ?? this.table,
      chain: chain ?? this.chain,
      action: action ?? this.action,
      protocol: protocol ?? this.protocol,
      srcAddress: srcAddress ?? this.srcAddress,
      dstAddress: dstAddress ?? this.dstAddress,
      dstPort: dstPort ?? this.dstPort,
      inInterface: inInterface ?? this.inInterface,
      outInterface: outInterface ?? this.outInterface,
      bytes: bytes ?? this.bytes,
      packets: packets ?? this.packets,
      isDisabled: isDisabled ?? this.isDisabled,
      isDynamic: isDynamic ?? this.isDynamic,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'table': table.name,
      'chain': chain,
      'action': action,
      'protocol': protocol,
      'srcAddress': srcAddress,
      'dstAddress': dstAddress,
      'dstPort': dstPort,
      'inInterface': inInterface,
      'outInterface': outInterface,
      'bytes': bytes,
      'packets': packets,
      'isDisabled': isDisabled,
      'isDynamic': isDynamic,
      'comment': comment,
    };
  }

  factory FirewallData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    final rawTable = (map['table'] ?? 'filter').toString().toLowerCase();
    final table = switch (rawTable) {
      'nat' => FirewallTable.nat,
      'mangle' => FirewallTable.mangle,
      'raw' => FirewallTable.raw,
      _ => FirewallTable.filter,
    };

    return FirewallData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      table: table,
      chain: (map['chain'] ?? 'forward').toString(),
      action: (map['action'] ?? 'accept').toString(),
      protocol: (map['protocol'] ?? 'any').toString(),
      srcAddress: (map['srcAddress'] ?? 'any').toString(),
      dstAddress: (map['dstAddress'] ?? 'any').toString(),
      dstPort: (map['dstPort'] ?? '').toString(),
      inInterface: (map['inInterface'] ?? '').toString(),
      outInterface: (map['outInterface'] ?? '').toString(),
      bytes: (map['bytes'] ?? '0 B').toString(),
      packets: (map['packets'] ?? '0').toString(),
      isDisabled: map['isDisabled'] == true,
      isDynamic: map['isDynamic'] == true,
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<FirewallData> sampleFirewallRules = [
  FirewallData(
    id: '*1',
    table: FirewallTable.nat,
    chain: 'srcnat',
    action: 'masquerade',
    outInterface: 'ether1-WAN-ISP',
    bytes: '142.6 GB',
    packets: '124.2M',
    comment: 'Default NAT ISP Rumahonline',
  ),
  FirewallData(
    id: '*2',
    table: FirewallTable.filter,
    chain: 'forward',
    action: 'fasttrack-connection',
    bytes: '98.1 GB',
    packets: '89.4M',
    comment: 'FastTrack established/related',
  ),
  FirewallData(
    id: '*3',
    table: FirewallTable.filter,
    chain: 'input',
    action: 'drop',
    protocol: 'tcp',
    dstPort: '8291,8728',
    inInterface: 'ether1-WAN-ISP',
    bytes: '48.2 MB',
    packets: '612.4K',
    comment: 'Blokir akses Winbox & API dari WAN',
  ),
  FirewallData(
    id: '*4',
    table: FirewallTable.nat,
    chain: 'dstnat',
    action: 'dst-nat',
    protocol: 'tcp',
    dstPort: '8554',
    inInterface: 'ether1-WAN-ISP',
    dstAddress: '192.168.88.20',
    bytes: '1.8 GB',
    packets: '2.1M',
    isDisabled: true,
    comment: 'Forward RTSP MediaMTX (cadangan)',
  ),
];
