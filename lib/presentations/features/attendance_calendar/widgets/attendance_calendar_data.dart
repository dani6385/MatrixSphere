import 'package:flutter/material.dart';

enum AttendanceCalendarStatus {
  present,
  late,
  leave,
  absent,
  holiday,
}

@immutable
class AttendanceCalendarRecord {
  final String id;
  final String workerId;
  final String workerName;
  final String department;
  final DateTime date;
  final String checkIn;
  final String? checkOut;
  final String shiftLabel;
  final AttendanceCalendarStatus status;
  final String? note;

  const AttendanceCalendarRecord({
    required this.id,
    required this.workerId,
    required this.workerName,
    required this.department,
    required this.date,
    required this.checkIn,
    this.checkOut,
    this.shiftLabel = 'Shift Pagi (WIB)',
    this.status = AttendanceCalendarStatus.present,
    this.note,
  });

  AttendanceCalendarRecord copyWith({
    String? id,
    String? workerId,
    String? workerName,
    String? department,
    DateTime? date,
    String? checkIn,
    String? checkOut,
    String? shiftLabel,
    AttendanceCalendarStatus? status,
    String? note,
  }) {
    return AttendanceCalendarRecord(
      id: id ?? this.id,
      workerId: workerId ?? this.workerId,
      workerName: workerName ?? this.workerName,
      department: department ?? this.department,
      date: date ?? this.date,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      shiftLabel: shiftLabel ?? this.shiftLabel,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }
}
