enum SecretServiceFilter { all, pppoe, l2tp, pptp, ovpn, any }

enum SecretStatusFilter { all, enabled, isolated, disabled }

class SecretData {
  final String id;
  final String name;
  final String password;
  final String service; // any, pppoe, l2tp, pptp, ovpn
  final String profile;
  final String localAddress;
  final String remoteAddress;
  final String routes;
  final String limitBytesIn;
  final String limitBytesOut;
  final bool isDisabled;
  final bool isIsolated;
  final String lastLoggedOut;
  final String comment;

  const SecretData({
    required this.id,
    required this.name,
    this.password = '',
    this.service = 'pppoe',
    this.profile = 'default',
    this.localAddress = '10.10.10.1',
    this.remoteAddress = '0.0.0.0',
    this.routes = '',
    this.limitBytesIn = '0',
    this.limitBytesOut = '0',
    this.isDisabled = false,
    this.isIsolated = false,
    this.lastLoggedOut = '-',
    this.comment = '',
  });

  SecretData copyWith({
    String? id,
    String? name,
    String? password,
    String? service,
    String? profile,
    String? localAddress,
    String? remoteAddress,
    String? routes,
    String? limitBytesIn,
    String? limitBytesOut,
    bool? isDisabled,
    bool? isIsolated,
    String? lastLoggedOut,
    String? comment,
  }) {
    return SecretData(
      id: id ?? this.id,
      name: name ?? this.name,
      password: password ?? this.password,
      service: service ?? this.service,
      profile: profile ?? this.profile,
      localAddress: localAddress ?? this.localAddress,
      remoteAddress: remoteAddress ?? this.remoteAddress,
      routes: routes ?? this.routes,
      limitBytesIn: limitBytesIn ?? this.limitBytesIn,
      limitBytesOut: limitBytesOut ?? this.limitBytesOut,
      isDisabled: isDisabled ?? this.isDisabled,
      isIsolated: isIsolated ?? this.isIsolated,
      lastLoggedOut: lastLoggedOut ?? this.lastLoggedOut,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'password': password,
      'service': service,
      'profile': profile,
      'localAddress': localAddress,
      'remoteAddress': remoteAddress,
      'routes': routes,
      'limitBytesIn': limitBytesIn,
      'limitBytesOut': limitBytesOut,
      'isDisabled': isDisabled,
      'isIsolated': isIsolated,
      'lastLoggedOut': lastLoggedOut,
      'comment': comment,
    };
  }

  factory SecretData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    return SecretData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      name: (map['name'] ?? 'unknown').toString(),
      password: (map['password'] ?? '').toString(),
      service: (map['service'] ?? 'pppoe').toString(),
      profile: (map['profile'] ?? 'default').toString(),
      localAddress: (map['localAddress'] ?? '10.10.10.1').toString(),
      remoteAddress: (map['remoteAddress'] ?? '0.0.0.0').toString(),
      routes: (map['routes'] ?? '').toString(),
      limitBytesIn: (map['limitBytesIn'] ?? '0').toString(),
      limitBytesOut: (map['limitBytesOut'] ?? '0').toString(),
      isDisabled: map['isDisabled'] == true,
      isIsolated: map['isIsolated'] == true,
      lastLoggedOut: (map['lastLoggedOut'] ?? '-').toString(),
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<SecretData> sampleSecrets = [
  SecretData(
    id: '*1',
    name: 'sec_rumahonline_01',
    password: '••••••',
    service: 'pppoe',
    profile: '30M-HOME',
    remoteAddress: '10.10.10.11',
    lastLoggedOut: '2026-12-23 18:40',
    comment: 'Pelanggan Blok A',
  ),
  SecretData(
    id: '*2',
    name: 'sec_rumahonline_02',
    password: '••••••',
    service: 'pppoe',
    profile: '20M-SHARED',
    remoteAddress: '10.10.10.12',
    isIsolated: true,
    lastLoggedOut: '2026-12-22 09:15',
    comment: 'Isolir jatuh tempo',
  ),
  SecretData(
    id: '*3',
    name: 'vpn_noc_remote',
    password: '••••••',
    service: 'l2tp',
    profile: 'VPN-ADMIN',
    remoteAddress: '172.16.99.2',
    isDisabled: true,
    lastLoggedOut: '2026-12-20 21:05',
    comment: 'Akses teknisi jarak jauh',
  ),
];
