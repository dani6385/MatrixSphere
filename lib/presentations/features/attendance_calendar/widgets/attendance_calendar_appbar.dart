import 'package:flutter/material.dart';

class AttendanceCalendarAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final DateTime focusedMonth;
  final bool isSyncing;
  final bool showLegend;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;
  final VoidCallback? onTodayTap;
  final VoidCallback? onToggleLegend;
  final VoidCallback? onRefreshTap;

  const AttendanceCalendarAppBar({
    super.key,
    this.title = 'Kalender Absensi',
    required this.focusedMonth,
    this.isSyncing = false,
    this.showLegend = true,
    this.onPreviousMonth,
    this.onNextMonth,
    this.onTodayTap,
    this.onToggleLegend,
    this.onRefreshTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  String _monthYearLabel(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          Text(
            _monthYearLabel(focusedMonth),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        if (onPreviousMonth != null)
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Bulan sebelumnya',
            onPressed: onPreviousMonth,
          ),
        if (onNextMonth != null)
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Bulan berikutnya',
            onPressed: onNextMonth,
          ),
        if (onTodayTap != null)
          TextButton(
            onPressed: onTodayTap,
            child: const Text('Hari ini'),
          ),
        PopupMenuButton<String>(
          tooltip: 'Opsi Kalender',
          onSelected: (value) {
            if (value == 'legend') onToggleLegend?.call();
            if (value == 'refresh') onRefreshTap?.call();
          },
          itemBuilder: (context) => [
            if (onToggleLegend != null)
              PopupMenuItem(
                value: 'legend',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    showLegend ? Icons.visibility_off : Icons.visibility,
                  ),
                  title: Text(
                    showLegend ? 'Sembunyikan legenda' : 'Tampilkan legenda',
                  ),
                ),
              ),
            if (onRefreshTap != null)
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.sync),
                  title: Text('Sinkronkan ulang'),
                ),
              ),
          ],
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: isSyncing
            ? const LinearProgressIndicator(minHeight: 2)
            : const SizedBox(height: 2),
      ),
    );
  }
}
