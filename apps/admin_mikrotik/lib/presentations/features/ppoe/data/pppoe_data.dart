enum PppoeSessionFilter { all, running, isolated, disabled }

class PppoeData {
  final String id;
  final String name;
  final String service;
  final String profile;
  final String localAddress;
  final String remoteAddress;
  final String callerId;
  final String uptime;
  final String rxRate;
  final String txRate;
  final String rxBytes;
  final String txBytes;
  final bool isRunning;
  final bool isIsolated;
  final bool isDisabled;
  final String comment;

  const PppoeData({
    required this.id,
    required this.name,
    this.service = 'pppoe-out',
    this.profile = '20M-SHARED',
    this.localAddress = '10.10.10.1',
    this.remoteAddress = '0.0.0.0',
    this.callerId = '',
    this.uptime = '0s',
    this.rxRate = '0 bps',
    this.txRate = '0 bps',
    this.rxBytes = '0 B',
    this.txBytes = '0 B',
    this.isRunning = true,
    this.isIsolated = false,
    this.isDisabled = false,
    this.comment = '',
  });

  PppoeData copyWith({
    String? id,
    String? name,
    String? service,
    String? profile,
    String? localAddress,
    String? remoteAddress,
    String? callerId,
    String? uptime,
    String? rxRate,
    String? txRate,
    String? rxBytes,
    String? txBytes,
    bool? isRunning,
    bool? isIsolated,
    bool? isDisabled,
    String? comment,
  }) {
    return PppoeData(
      id: id ?? this.id,
      name: name ?? this.name,
      service: service ?? this.service,
      profile: profile ?? this.profile,
      localAddress: localAddress ?? this.localAddress,
      remoteAddress: remoteAddress ?? this.remoteAddress,
      callerId: callerId ?? this.callerId,
      uptime: uptime ?? this.uptime,
      rxRate: rxRate ?? this.rxRate,
      txRate: txRate ?? this.txRate,
      rxBytes: rxBytes ?? this.rxBytes,
      txBytes: txBytes ?? this.txBytes,
      isRunning: isRunning ?? this.isRunning,
      isIsolated: isIsolated ?? this.isIsolated,
      isDisabled: isDisabled ?? this.isDisabled,
      comment: comment ?? this.comment,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'service': service,
      'profile': profile,
      'localAddress': localAddress,
      'remoteAddress': remoteAddress,
      'callerId': callerId,
      'uptime': uptime,
      'rxRate': rxRate,
      'txRate': txRate,
      'rxBytes': rxBytes,
      'txBytes': txBytes,
      'isRunning': isRunning,
      'isIsolated': isIsolated,
      'isDisabled': isDisabled,
      'comment': comment,
    };
  }

  factory PppoeData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    return PppoeData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      name: (map['name'] ?? 'unknown').toString(),
      service: (map['service'] ?? 'pppoe').toString(),
      profile: (map['profile'] ?? 'default').toString(),
      localAddress: (map['localAddress'] ?? '10.10.10.1').toString(),
      remoteAddress: (map['remoteAddress'] ?? '0.0.0.0').toString(),
      callerId: (map['callerId'] ?? '').toString(),
      uptime: (map['uptime'] ?? '0s').toString(),
      rxRate: (map['rxRate'] ?? '0 bps').toString(),
      txRate: (map['txRate'] ?? '0 bps').toString(),
      rxBytes: (map['rxBytes'] ?? '0 B').toString(),
      txBytes: (map['txBytes'] ?? '0 B').toString(),
      isRunning: map['isRunning'] != false,
      isIsolated: map['isIsolated'] == true,
      isDisabled: map['isDisabled'] == true,
      comment: (map['comment'] ?? '').toString(),
    );
  }
}

const List<PppoeData> samplePppoeSessions = [
  PppoeData(
    id: '*101',
    name: 'pppoe_rumahonline_01',
    service: 'pppoe-server1',
    profile: '30M-HOME',
    remoteAddress: '10.10.10.11',
    callerId: 'A4:2B:8C:10:01:01',
    uptime: '3d 08h 14m',
    rxRate: '24.6 Mbps',
    txRate: '8.2 Mbps',
    rxBytes: '41.2 GB',
    txBytes: '12.4 GB',
    isRunning: true,
    comment: 'ONT Blok A',
  ),
  PppoeData(
    id: '*102',
    name: 'pppoe_rumahonline_02',
    service: 'pppoe-server1',
    profile: '20M-SHARED',
    remoteAddress: '10.10.10.12',
    callerId: 'A4:2B:8C:10:01:02',
    uptime: '14h 22m',
    rxRate: '0 bps',
    txRate: '0 bps',
    rxBytes: '6.8 GB',
    txBytes: '1.9 GB',
    isRunning: true,
    isIsolated: true,
    comment: 'Isolir tagihan',
  ),
  PppoeData(
    id: '*103',
    name: 'pppoe_rumahonline_03',
    service: 'pppoe-server1',
    profile: '50M-DEDICATED',
    remoteAddress: '10.10.10.13',
    callerId: 'A4:2B:8C:10:01:03',
    uptime: '0s',
    rxRate: '0 bps',
    txRate: '0 bps',
    rxBytes: '0 B',
    txBytes: '0 B',
    isRunning: false,
    isDisabled: true,
    comment: 'Sesi dinonaktifkan',
  ),
];
