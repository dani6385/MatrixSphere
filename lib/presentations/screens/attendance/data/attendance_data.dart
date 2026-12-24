import 'package:matrix_sphere/presentations/screens/attendance/widgets/attendance_main_drawer.dart';

enum WorkerGroup { all, seller, matrix }

enum AttendanceStatus { present, late, leave, absent }

class AttendanceRecord {
  final String id;
  final String workerId; // UID karyawan / Firebase Auth UID
  final String workerName;
  final WorkerGroup group;
  final String roleTitle;
  final String locationLabel;
  final String shiftLabel;
  final String? checkInTime;
  final String? checkOutTime;
  final bool isVerifiedByLocation;
  final AttendanceStatus status;
  final String notes;

  const AttendanceRecord({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.group,
    required this.roleTitle,
    required this.locationLabel,
    required this.shiftLabel,
    this.checkInTime,
    this.checkOutTime,
    this.isVerifiedByLocation = true,
    this.status = AttendanceStatus.absent,
    this.notes = '',
  });

  String get uid => workerId;

  AttendanceRecord copyWith({
    String? id,
    String? workerId,
    String? workerName,
    WorkerGroup? group,
    String? roleTitle,
    String? locationLabel,
    String? shiftLabel,
    String? checkInTime,
    String? checkOutTime,
    bool? isVerifiedByLocation,
    AttendanceStatus? status,
    String? notes,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      workerName: workerName ?? this.workerName,
      group: group ?? this.group,
      roleTitle: roleTitle ?? this.roleTitle,
      locationLabel: locationLabel ?? this.locationLabel,
      shiftLabel: shiftLabel ?? this.shiftLabel,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      isVerifiedByLocation: isVerifiedByLocation ?? this.isVerifiedByLocation,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'workerId': workerId,
      'workerName': workerName,
      'group': group.name,
      'roleTitle': roleTitle,
      'locationLabel': locationLabel,
      'shiftLabel': shiftLabel,
      'checkInTime': checkInTime,
      'checkOutTime': checkOutTime,
      'isVerifiedByLocation': isVerifiedByLocation,
      'status': status.name,
      'notes': notes,
    };
  }

  factory AttendanceRecord.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    final rawGroup = (map['group'] ?? 'matrix').toString().toLowerCase();
    final group = switch (rawGroup) {
      'seller' => WorkerGroup.seller,
      'matrix' => WorkerGroup.matrix,
      _ => WorkerGroup.all,
    };

    final rawStatus = (map['status'] ?? 'absent').toString().toLowerCase();
    final status = switch (rawStatus) {
      'present' => AttendanceStatus.present,
      'late' => AttendanceStatus.late,
      'leave' => AttendanceStatus.leave,
      _ => AttendanceStatus.absent,
    };

    return AttendanceRecord(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      workerId: (map['workerId'] ?? map['uid'] ?? '').toString(),
      workerName: (map['workerName'] ?? 'Karyawan').toString(),
      group: group,
      roleTitle: (map['roleTitle'] ?? '-').toString(),
      locationLabel: (map['locationLabel'] ?? '-').toString(),
      shiftLabel: (map['shiftLabel'] ?? 'Shift Pagi').toString(),
      checkInTime: map['checkInTime']?.toString(),
      checkOutTime: map['checkOutTime']?.toString(),
      isVerifiedByLocation: map['isVerifiedByLocation'] == true,
      status: status,
      notes: (map['notes'] ?? '').toString(),
    );
  }
}

class AttendanceRecordData {
  final String id;
  final String dateKey;
  final String employeeId;
  final String employeeName;
  final String checkInTime;
  final String checkOutTime;
  final double distanceMeters;
  final bool isInRange;
  final String status; // Hadir, Terlambat, Izin, Libur
  final String note;

  const AttendanceRecordData({
    required this.id,
    required this.dateKey,
    required this.employeeId,
    required this.employeeName,
    required this.checkInTime,
    required this.checkOutTime,
    required this.distanceMeters,
    required this.isInRange,
    required this.status,
    this.note = '',
  });

  String get uid => employeeId;

  AttendanceRecordData copyWith({
    String? id,
    String? dateKey,
    String? employeeId,
    String? employeeName,
    String? checkInTime,
    String? checkOutTime,
    double? distanceMeters,
    bool? isInRange,
    String? status,
    String? note,
  }) {
    return AttendanceRecordData(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      isInRange: isInRange ?? this.isInRange,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dateKey': dateKey,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'checkInTime': checkInTime,
      'checkOutTime': checkOutTime,
      'distanceMeters': distanceMeters,
      'isInRange': isInRange,
      'status': status,
      'note': note,
    };
  }

  factory AttendanceRecordData.fromMap(
    Map<dynamic, dynamic> map, {
    String? fallbackId,
  }) {
    return AttendanceRecordData(
      id: (map['id'] ?? fallbackId ?? '').toString(),
      dateKey: (map['dateKey'] ?? '').toString(),
      employeeId: (map['employeeId'] ?? map['uid'] ?? '').toString(),
      employeeName: (map['employeeName'] ?? '').toString(),
      checkInTime: (map['checkInTime'] ?? '').toString(),
      checkOutTime: (map['checkOutTime'] ?? '').toString(),
      distanceMeters:
          double.tryParse((map['distanceMeters'] ?? '0').toString()) ?? 0.0,
      isInRange: map['isInRange'] == true,
      status: (map['status'] ?? 'Hadir').toString(),
      note: (map['note'] ?? '').toString(),
    );
  }
}

class AttendanceHardcodeData {
  static const String appTitle = 'Absensi Wajah & Lokasi';
  static const String appVersion = '1.0.0-hardcode';
  static const String defaultShopId = 'rumahonline-cianjur';
  static const String defaultEmployeeId = 'EMP-DN-1989';
  static const String defaultEmployeeName = 'Dani Nurjaman';
  static const String defaultEmployeeRole = 'Teknisi Pengairan & Kelistrikan';
  static const String defaultCompanyName = 'Rumahonline • MatrixSphere';
  static const String defaultCompanyTagline = 'Cinangsi, Cianjur (GMT+7)';

  static const double maxRadiusMeters = 100.0;
  static const double defaultLatitude = -6.8168;
  static const double defaultLongitude = 107.1425;
  static const double defaultDistanceToOffice = 18.4;

  static const String defaultCheckInTime = '07:54';
  static const String defaultCheckOutTime = '17:02';

  static const AttendanceDrawerUser defaultUser = AttendanceDrawerUser(
    name: defaultEmployeeName,
    roleOrEmail: defaultEmployeeRole,
  );

  static const AttendanceDrawerCompany defaultCompany = AttendanceDrawerCompany(
    name: defaultCompanyName,
    taglineOrAddress: defaultCompanyTagline,
  );

  static const List<AttendanceRecord> sampleRecords = [
    AttendanceRecord(
      id: 'rec-01',
      workerId: 'UID-MATRIX-001',
      workerName: 'Dani Nurjaman',
      group: WorkerGroup.matrix,
      roleTitle: 'Teknisi Pengairan & Kelistrikan',
      locationLabel: 'Rumah Pompa Cinangsi',
      shiftLabel: '07:30 - 16:30',
      checkInTime: '07:54',
      checkOutTime: null,
      isVerifiedByLocation: true,
      status: AttendanceStatus.present,
      notes: 'Cek panel RS485 & pompa 1.5 PK',
    ),
    AttendanceRecord(
      id: 'rec-02',
      workerId: 'UID-SELLER-002',
      workerName: 'Rina Kusuma',
      group: WorkerGroup.seller,
      roleTitle: 'Admin Toko & CS',
      locationLabel: 'Outlet Cianjur Kota',
      shiftLabel: '08:00 - 17:00',
      checkInTime: '08:19',
      checkOutTime: null,
      isVerifiedByLocation: true,
      status: AttendanceStatus.late,
      notes: 'Kendala lalu lintas pagi',
    ),
    AttendanceRecord(
      id: 'rec-03',
      workerId: 'UID-MATRIX-003',
      workerName: 'Budi Santoso',
      group: WorkerGroup.matrix,
      roleTitle: 'NOC & Mikrotik Support',
      locationLabel: 'POP Rumahonline',
      shiftLabel: '08:00 - 17:00',
      checkInTime: null,
      checkOutTime: null,
      isVerifiedByLocation: false,
      status: AttendanceStatus.absent,
      notes: 'Belum melakukan check-in',
    ),
  ];

  static const List<AttendanceRecordData> sampleHistory = [
    AttendanceRecordData(
      id: 'att-01',
      dateKey: '2026-12-24',
      employeeId: defaultEmployeeId,
      employeeName: defaultEmployeeName,
      checkInTime: '07:54',
      checkOutTime: '17:02',
      distanceMeters: 18.4,
      isInRange: true,
      status: 'Hadir',
      note: 'Shift pagi • Pompa & jaringan',
    ),
    AttendanceRecordData(
      id: 'att-02',
      dateKey: '2026-12-23',
      employeeId: defaultEmployeeId,
      employeeName: defaultEmployeeName,
      checkInTime: '07:58',
      checkOutTime: '17:15',
      distanceMeters: 24.0,
      isInRange: true,
      status: 'Hadir',
      note: 'Maintenance Mikrotik & Omada',
    ),
    AttendanceRecordData(
      id: 'att-03',
      dateKey: '2026-12-22',
      employeeId: defaultEmployeeId,
      employeeName: defaultEmployeeName,
      checkInTime: '08:19',
      checkOutTime: '17:05',
      distanceMeters: 41.2,
      isInRange: true,
      status: 'Terlambat',
      note: 'Cek jalur RS485 pompa',
    ),
  ];
}
