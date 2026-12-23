enum NatChainFilter { all, srcnat, dstnat }

enum NatStatusFilter { all, enabled, disabled }

enum NatChain { srcnat, dstnat }

class NatData {
  final String id;
  final NatChain chain;
  final String action; // masquerade, dst-nat, src-nat, netmap, redirect
  final String protocol; // tcp, udp, icmp, any
  final String srcAddress;
  final String dstAddress;
  final String srcPort;
  final String dstPort;
  final String toAddresses;
  final String toPorts;
  final String inInterface;
  final String outInterface;
  final String bytes;
  final String packets;
  final bool isDisabled;
  final bool isDynamic;
  final String comment;

  const NatData({
    required this.id,
    required this.chain,
    required this.action,
    this.protocol = 'any',
    this.srcAddress = 'any',
    this.dstAddress = 'any',
    this.srcPort = '',
    this.dstPort = '',
    this.toAddresses = '',
    this.toPorts = '',
    this.inInterface = '',
    this.outInterface = '',
    this.bytes = '0 B',
    this.packets = '0',
    this.isDisabled = false,
    this.isDynamic = false,
    this.comment = '',
  });

  NatData copyWith({
    String? id,
    NatChain? chain,
    String? action,
    String? protocol,
    String? srcAddress,
    String? dstAddress,
    String? srcPort,
    String? dstPort,
    String? toAddresses,
    String? toPorts,
    String? inInterface,
    String? outInterface,
    String? bytes,
    String? packets,
    bool? isDisabled,
    bool? isDynamic,
    String? comment,
  }) {
    return NatData(
      id: id ?? this.id,
      chain: chain ?? this.chain,
      action: action ?? this.action,
      protocol: protocol ?? this.protocol,
      srcAddress: srcAddress ?? this.srcAddress,
      dstAddress: dstAddress ?? this.dstAddress,
      srcPort: srcPort ?? this.srcPort,
      dstPort: dstPort ?? this.dstPort,
      toAddresses: toAddresses ?? this.toAddresses,
      toPorts: toPorts ?? this.toPorts,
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
      'chain': chain.name,
      'action': action,
      'protocol': protocol,
      'srcAddress': srcAddress,
      'dstAddress': dstAddress,
      'srcPort': srcPort,
      'dstPort': dstPort,
      'toAddresses': toAddresses,
      'toPorts': toPorts,
      'inInterface': inInterface,
      'outInterface': outInterface,
      'bytes': bytes,
      'packets': packets,
      'isDisabled': isDisabled,
      'isDynamic': isDynamic,
      'comment': comment,
    };
  }

  factory NatData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    final rawChain = (map['chain'] ?? 'srcnat').toString().toLowerCase();
    return NatData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      chain: rawChain == 'dstnat' ? NatChain.dstnat : NatChain.srcnat,
      action: (map['action'] ?? 'masquerade').toString(),
      protocol: (map['protocol'] ?? 'any').toString(),
      srcAddress: (map['srcAddress'] ?? 'any').toString(),
      dstAddress: (map['dstAddress'] ?? 'any').toString(),
      srcPort: (map['srcPort'] ?? '').toString(),
      dstPort: (map['dstPort'] ?? '').toString(),
      toAddresses: (map['toAddresses'] ?? '').toString(),
      toPorts: (map['toPorts'] ?? '').toString(),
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

const List<NatData> sampleNatRules = [
  NatData(
    id: '*1',
    chain: NatChain.srcnat,
    action: 'masquerade',
    outInterface: 'ether1-WAN-ISP',
    bytes: '142.6 GB',
    packets: '124.2M',
    comment: 'Masquerade utama Rumahonline',
  ),
  NatData(
    id: '*2',
    chain: NatChain.dstnat,
    action: 'dst-nat',
    protocol: 'tcp',
    dstPort: '8554',
    inInterface: 'ether1-WAN-ISP',
    toAddresses: '192.168.88.20',
    toPorts: '8554',
    bytes: '1.8 GB',
    packets: '2.1M',
    comment: 'Port forward MediaMTX RTSP',
  ),
  NatData(
    id: '*3',
    chain: NatChain.dstnat,
    action: 'redirect',
    protocol: 'tcp',
    dstPort: '80,443',
    inInterface: 'bridge1-LAN',
    toPorts: '8080',
    bytes: '312.4 MB',
    packets: '410.2K',
    isDisabled: true,
    comment: 'Redirect captive portal / isolir',
  ),
];
