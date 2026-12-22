import 'package:flutter/material.dart';

enum AttendanceStatus {
  present,
  late,
  leave,
  absent,
}

@immutable
class AttendanceHistoryItem {
  final String id;
  final String workerId;
  final String workerName;
  final String department;
  final DateTime date;
  final String checkIn;
  final String? checkOut;
  final String shiftLabel;
  final String locationLabel;
  final AttendanceStatus status;
  final String? note;

  const AttendanceHistoryItem({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.department,
    required this.date,
    required this.checkIn,
    this.checkOut,
    this.shiftLabel = 'Shift Pagi (WIB)',
    this.locationLabel = 'Lokasi Kerja',
    this.status = AttendanceStatus.present,
    this.note,
  });

  AttendanceHistoryItem copyWith({
    String? id,
    String? workerId,
    String? workerName,
    String? department,
    DateTime? date,
    String? checkIn,
    String? checkOut,
    String? shiftLabel,
    String? locationLabel,
    AttendanceStatus? status,
    String? note,
  }) {
    return AttendanceHistoryItem(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      workerName: workerName ?? this.workerName,
      department: department ?? this.department,
      date: date ?? this.date,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      shiftLabel: shiftLabel ?? this.shiftLabel,
      locationLabel: locationLabel ?? this.locationLabel,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }
}
