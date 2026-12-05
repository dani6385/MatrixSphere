import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class WorkerAttendanceSection extends StatelessWidget {
  final List<WorkerAttendanceItem> attendances;

  const WorkerAttendanceSection({
    super.key,
    required this.attendances,
  });

  @override
  Widget build(BuildContext context) {
    if (attendances.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Belum ada data absensi pekerja.'),
      );
    }

    return Column(
      children: attendances.map((att) {
        final isPresent = att.status == 'Hadir';
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              child: Text(
                att.workerName.isNotEmpty ? att.workerName[0] : '?',
              ),
            ),
            title: Text(
              att.workerName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${att.roleLabel} • ${att.employerScope}'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  att.status,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isPresent ? Colors.green : Colors.orange,
                  ),
                ),
                Text(
                  att.checkInTime,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}