import 'package:flutter/material.dart';

enum WorkerGroup { all, seller, matrix }

enum AttendanceStatus { present, late, leave, absent }

@immutable
class AttendanceRecord {
  final String id;
  final String workerName;
  final String roleTitle;
  final WorkerGroup group; // seller atau matrix
  final String locationLabel; // misal: Booth Live 01 / NOC Cianjur
  final String shiftLabel; // misal: Shift Pagi 08:00-17:00
  final String? checkInTime;
  final String? checkOutTime;
  final AttendanceStatus status;
  final bool isVerifiedByLocation;
  final String notes;

  const AttendanceRecord({
    required this.id,
    required this.workerName,
    required this.roleTitle,
    required this.group,
    required this.locationLabel,
    required this.shiftLabel,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.isVerifiedByLocation = true,
    this.notes = '',
  });

  AttendanceRecord copyWith({
    String? id,
    String? workerName,
    String? roleTitle,
    WorkerGroup? group,
    String? locationLabel,
    String? shiftLabel,
    String? checkInTime,
    String? checkOutTime,
    AttendanceStatus? status,
    bool? isVerifiedByLocation,
    String? notes,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      workerName: workerName ?? this.workerName,
      roleTitle: roleTitle ?? this.roleTitle,
      group: group ?? this.group,
      locationLabel: locationLabel ?? this.locationLabel,
      shiftLabel: shiftLabel ?? this.shiftLabel,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      status: status ?? this.status,
      isVerifiedByLocation: isVerifiedByLocation ?? this.isVerifiedByLocation,
      notes: notes ?? this.notes,
    );
  }
}

abstract final class AttendanceSeed {
  static List<AttendanceRecord> todayRecords() {
    return const [
      AttendanceRecord(
        id: 'ATT-SLR-01',
        workerName: 'Rina Marlina',
        roleTitle: 'Host Live & Admin Order',
        group: WorkerGroup.seller,
        locationLabel: 'Studio Seller Sphere • Room A',
        shiftLabel: 'Shift Pagi (08:00 - 16:00)',
        checkInTime: '07:54',
        checkOutTime: null,
        status: AttendanceStatus.present,
        isVerifiedByLocation: true,
        notes: 'Siap sesi flash sale pagi.',
      ),
      AttendanceRecord(
        id: 'ATT-SLR-02',
        workerName: 'Fajar Hidayat',
        roleTitle: 'Packing & QC Batch',
        group: WorkerGroup.seller,
        locationLabel: 'Gudang Store Utama',
        shiftLabel: 'Shift Pagi (08:00 - 16:00)',
        checkInTime: '08:19',
        checkOutTime: null,
        status: AttendanceStatus.late,
        isVerifiedByLocation: true,
        notes: 'Terlambat 19 menit (kepadatan jalur masuk).',
      ),
      AttendanceRecord(
        id: 'ATT-MTX-01',
        workerName: 'Dani Nurjaman',
        roleTitle: 'Teknisi Pengairan & Kelistrikan',
        group: WorkerGroup.matrix,
        locationLabel: 'Pompa & NOC Lapangan',
        shiftLabel: 'Shift Pagi (08:00 - 17:00)',
        checkInTime: '07:48',
        checkOutTime: null,
        status: AttendanceStatus.present,
        isVerifiedByLocation: true,
        notes: 'Cek telemetry RS485 & Omada Central.',
      ),
      AttendanceRecord(
        id: 'ATT-MTX-02',
        workerName: 'Bagas Saputra',
        roleTitle: 'Operator Monitor & Tiket',
        group: WorkerGroup.matrix,
        locationLabel: 'Matrix HQ • Ruang Kontrol',
        shiftLabel: 'Shift Pagi (08:00 - 17:00)',
        checkInTime: null,
        checkOutTime: null,
        status: AttendanceStatus.leave,
        isVerifiedByLocation: false,
        notes: 'Cuti tahunan terverifikasi.',
      ),
      AttendanceRecord(
        id: 'ATT-SLR-03',
        workerName: 'Dian Pertiwi',
        roleTitle: 'CS Chat Seller',
        group: WorkerGroup.seller,
        locationLabel: 'Remote / Store Cabang',
        shiftLabel: 'Shift Siang (12:00 - 20:00)',
        checkInTime: null,
        checkOutTime: null,
        status: AttendanceStatus.absent,
        isVerifiedByLocation: false,
        notes: 'Belum melakukan check-in.',
      ),
    ];
  }
}
