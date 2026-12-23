enum DhcpLeaseFilter { all, bound, staticLease, waiting, blocked }

class DhcpLeaseData {
  final String id;
  final String address;
  final String macAddress;
  final String server;
  final String hostName;
  final String clientId;
  final String addressLists;
  final String status; // bound, waiting, offered, blocked
  final String expiresAfter;
  final String lastSeen;
  final bool isDynamic;
  final bool isBlocked;
  final bool isDisabled;
  final String comment;

  const DhcpLeaseData({
    required this.id,
    required this.address,
    required this.macAddress,
    this.server = 'dhcp-bridge1',
    this.hostName = 'unknown',
    this.clientId = '',
    this.addressLists = '',
    this.status = 'bound',
    this.expiresAfter = '23h59m59s',
    this.lastSeen = '1s',
    this.isDynamic = true,
    this.isBlocked = false,
    this.isDisabled = false,
    this.comment = '',
  });

  DhcpLeaseData copyWith({
    String? id,
    String? address,
    String? macAddress,
    String? server,
    String? hostName,
    String? clientId,
    String? addressLists,
    String? status,
    String? expiresAfter,
    String? lastSeen,
    bool? isDynamic,
    bool? isBlocked,
    bool? isDisabled,
    String? comment,
  }) {
    return DhcpLeaseData(
      id: id ?? this.id,
      address: address ?? this.address,
      macAddress: macAddress ?? this.macAddress,
      server: server ?? this.server,
      hostName: hostName ?? this.hostName,
      clientId: clientId ?? this.clientId,
      addressLists: addressLists ?? this.addressLists,
      status: status ?? this.status,
      expiresAfter: expiresAfter ?? this.expiresAfter,
      lastSeen: lastSeen ?? this.lastSeen,
      isDynamic: isDynamic ?? this.isDynamic,
      isBlocked: isBlocked ?? this.isBlocked,
      isDisabled: isDisabled ?? this.isDisabled,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'address': address,
      'macAddress': macAddress,
      'server': server,
      'hostName': hostName,
      'clientId': clientId,
      'addressLists': addressLists,
      'status': status,
      'expiresAfter': expiresAfter,
      'lastSeen': lastSeen,
      'isDynamic': isDynamic,
      'isBlocked': isBlocked,
      'isDisabled': isDisabled,
      'comment': comment,
    };
  }

  factory DhcpLeaseData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    return DhcpLeaseData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      address: (map['address'] ?? '0.0.0.0').toString(),
      macAddress: (map['macAddress'] ?? '00:00:00:00:00:00').toString(),
      server: (map['server'] ?? 'dhcp-bridge1').toString(),
      hostName: (map['hostName'] ?? 'unknown').toString(),
      clientId: (map['clientId'] ?? '').toString(),
      addressLists: (map['addressLists'] ?? '').toString(),
      status: (map['status'] ?? 'bound').toString(),
      expiresAfter: (map['expiresAfter'] ?? '0s').toString(),
      lastSeen: (map['lastSeen'] ?? '0s').toString(),
      isDynamic: map['isDynamic'] != false,
      isBlocked: map['isBlocked'] == true,
      isDisabled: map['isDisabled'] == true,
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<DhcpLeaseData> sampleDhcpLeases = [
  DhcpLeaseData(
    id: '*301',
    address: '192.168.88.102',
    macAddress: '70:4F:57:11:3C:88',
    server: 'dhcp-bridge1',
    hostName: 'danz-pc-win',
    status: 'bound',
    expiresAfter: '22h14m05s',
    lastSeen: '2s',
    isDynamic: false,
    comment: 'Static NOC workstation',
  ),
  DhcpLeaseData(
    id: '*302',
    address: '192.168.88.145',
    macAddress: 'E4:5F:01:22:9A:01',
    server: 'dhcp-bridge1',
    hostName: 'esp32-pump-node',
    status: 'bound',
    expiresAfter: '18h40m12s',
    lastSeen: '8s',
    isDynamic: true,
    comment: 'Telemetri pompa',
  ),
  DhcpLeaseData(
    id: '*303',
    address: '192.168.88.210',
    macAddress: 'DC:A6:32:77:10:5E',
    server: 'dhcp-bridge1',
    hostName: 'unknown-device',
    status: 'blocked',
    expiresAfter: '0s',
    lastSeen: '3h',
    isDynamic: false,
    isBlocked: true,
    comment: 'Diblokir dari LAN',
  ),
  DhcpLeaseData(
    id: '*304',
    address: '192.168.88.225',
    macAddress: 'B8:27:EB:44:09:12',
    server: 'dhcp-bridge1',
    hostName: 'nvr-cam-lab',
    status: 'waiting',
    expiresAfter: '0s',
    lastSeen: '1d',
    isDynamic: false,
    isDisabled: true,
    comment: 'Static lease nonaktif',
  ),
];
