enum HotspotSessionFilter { all, active, blocked, disabled }

class HotspotData {
  final String id;
  final String user;
  final String server;
  final String address;
  final String macAddress;
  final String profile;
  final String uptime;
  final String sessionTimeLeft;
  final String rxRate;
  final String txRate;
  final String rxBytes;
  final String txBytes;
  final bool isActive;
  final bool isBlocked;
  final bool isDisabled;
  final bool fromRadius;
  final String comment;

  const HotspotData({
    required this.id,
    required this.user,
    this.server = 'hs-rumahonline',
    this.address = '0.0.0.0',
    this.macAddress = '00:00:00:00:00:00',
    this.profile = 'default',
    this.uptime = '0s',
    this.sessionTimeLeft = '-',
    this.rxRate = '0 bps',
    this.txRate = '0 bps',
    this.rxBytes = '0 B',
    this.txBytes = '0 B',
    this.isActive = true,
    this.isBlocked = false,
    this.isDisabled = false,
    this.fromRadius = false,
    this.comment = '',
  });

  HotspotData copyWith({
    String? id,
    String? user,
    String? server,
    String? address,
    String? macAddress,
    String? profile,
    String? uptime,
    String? sessionTimeLeft,
    String? rxRate,
    String? txRate,
    String? rxBytes,
    String? txBytes,
    bool? isActive,
    bool? isBlocked,
    bool? isDisabled,
    bool? fromRadius,
    String? comment,
  }) {
    return HotspotData(
      id: id ?? this.id,
      user: user ?? this.user,
      server: server ?? this.server,
      address: address ?? this.address,
      macAddress: macAddress ?? this.macAddress,
      profile: profile ?? this.profile,
      uptime: uptime ?? this.uptime,
      sessionTimeLeft: sessionTimeLeft ?? this.sessionTimeLeft,
      rxRate: rxRate ?? this.rxRate,
      txRate: txRate ?? this.txRate,
      rxBytes: rxBytes ?? this.rxBytes,
      txBytes: txBytes ?? this.txBytes,
      isActive: isActive ?? this.isActive,
      isBlocked: isBlocked ?? this.isBlocked,
      isDisabled: isDisabled ?? this.isDisabled,
      fromRadius: fromRadius ?? this.fromRadius,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user': user,
      'server': server,
      'address': address,
      'macAddress': macAddress,
      'profile': profile,
      'uptime': uptime,
      'sessionTimeLeft': sessionTimeLeft,
      'rxRate': rxRate,
      'txRate': txRate,
      'rxBytes': rxBytes,
      'txBytes': txBytes,
      'isActive': isActive,
      'isBlocked': isBlocked,
      'isDisabled': isDisabled,
      'fromRadius': fromRadius,
      'comment': comment,
    };
  }

  factory HotspotData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    return HotspotData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      user: (map['user'] ?? 'unknown').toString(),
      server: (map['server'] ?? 'hs-rumahonline').toString(),
      address: (map['address'] ?? '0.0.0.0').toString(),
      macAddress: (map['macAddress'] ?? '00:00:00:00:00:00').toString(),
      profile: (map['profile'] ?? 'default').toString(),
      uptime: (map['uptime'] ?? '0s').toString(),
      sessionTimeLeft: (map['sessionTimeLeft'] ?? '-').toString(),
      rxRate: (map['rxRate'] ?? '0 bps').toString(),
      txRate: (map['txRate'] ?? '0 bps').toString(),
      rxBytes: (map['rxBytes'] ?? '0 B').toString(),
      txBytes: (map['txBytes'] ?? '0 B').toString(),
      isActive: map['isActive'] != false,
      isBlocked: map['isBlocked'] == true,
      isDisabled: map['isDisabled'] == true,
      fromRadius: map['fromRadius'] == true,
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<HotspotData> sampleHotspotUsers = [
  HotspotData(
    id: '*201',
    user: 'vch_24h_8841',
    server: 'hs-rumahonline',
    address: '192.168.10.45',
    macAddress: 'E4:5F:01:22:9A:01',
    profile: '10M-24H',
    uptime: '3h 15m',
    sessionTimeLeft: '20h 45m',
    rxRate: '9.4 Mbps',
    txRate: '2.8 Mbps',
    rxBytes: '640 MB',
    txBytes: '140 MB',
    isActive: true,
    comment: 'Voucher tamu',
  ),
  HotspotData(
    id: '*202',
    user: 'guest_9920',
    server: 'hs-rumahonline',
    address: '192.168.10.99',
    macAddress: 'DC:A6:32:77:10:5E',
    profile: '5M-1H',
    uptime: '12m',
    sessionTimeLeft: '0s',
    rxRate: '0 bps',
    txRate: '0 bps',
    rxBytes: '18 MB',
    txBytes: '4 MB',
    isActive: false,
    isBlocked: true,
    comment: 'MAC diblokir',
  ),
  HotspotData(
    id: '*203',
    user: 'member_hotspot_03',
    server: 'hs-rumahonline',
    address: '192.168.10.61',
    macAddress: '70:4F:57:11:3C:88',
    profile: '20M-BULANAN',
    uptime: '0s',
    sessionTimeLeft: '-',
    rxRate: '0 bps',
    txRate: '0 bps',
    rxBytes: '0 B',
    txBytes: '0 B',
    isActive: false,
    isDisabled: true,
    comment: 'Akun dinonaktifkan',
  ),
];
