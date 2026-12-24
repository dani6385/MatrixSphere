import 'package:flutter/material.dart';
import '../data/attendance_data.dart';

class AttendanceEndDrawer extends StatelessWidget {
  const AttendanceEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.blueAccent),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Panel Absensi',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Radius maks: ${AttendanceHardcodeData.maxRadiusMeters} m',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          ...AttendanceHardcodeData.sampleHistory.map(
            (item) => ListTile(
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text('${item.dateKey} • ${item.status}'),
              subtitle: Text('In ${item.checkInTime} / Out ${item.checkOutTime}'),
            ),
          ),
        ],
      ),
    );
  }
}
