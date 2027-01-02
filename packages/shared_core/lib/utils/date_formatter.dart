/// Pemformat tanggal dan waktu berbahasa Indonesia (tanpa paket `intl`).
class DateFormatter {
  DateFormatter._();

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _fullMonths = [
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

  /// Mengubah milidetik epoch ke `DateTime` lokal (atau `null` bila tidak valid).
  static DateTime? fromTimestampMs(int? timestampMs) {
    if (timestampMs == null || timestampMs <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(timestampMs).toLocal();
  }

  /// Format tanggal singkat atau lengkap: `02 Jan 2027` / `02 Januari 2027`.
  static String formatDate(DateTime date, {bool fullMonth = false}) {
    final DateTime local = date.toLocal();
    final String day = local.day.toString().padLeft(2, '0');
    final String month = (fullMonth ? _fullMonths : _shortMonths)[local.month - 1];
    return '$day $month ${local.year}';
  }

  /// Format jam: `11:20` (atau `11:20:05` bila [withSeconds] = `true`).
  static String formatTime(DateTime date, {bool withSeconds = false}) {
    final DateTime local = date.toLocal();
    final String hour = local.hour.toString().padLeft(2, '0');
    final String minute = local.minute.toString().padLeft(2, '0');
    if (!withSeconds) return '$hour:$minute';
    final String second = local.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  /// Format tanggal + jam: `02 Jan 2027 11:20`.
  static String formatDateTime(
    DateTime date, {
    bool fullMonth = false,
    bool withSeconds = false,
    String separator = ' ',
  }) {
    return '${formatDate(date, fullMonth: fullMonth)}$separator'
        '${formatTime(date, withSeconds: withSeconds)}';
  }

  /// Format waktu relatif Indonesia: `Baru saja`, `5 menit lalu`, `Kemarin`, dll.
  static String formatRelative(DateTime date, {DateTime? now}) {
    final DateTime local = date.toLocal();
    final DateTime reference = (now ?? DateTime.now()).toLocal();
    final Duration diff = reference.difference(local);

    if (diff.isNegative) {
      final Duration ahead = diff.abs();
      if (ahead.inMinutes < 1) return 'Sebentar lagi';
      if (ahead.inHours < 1) return '${ahead.inMinutes} menit lagi';
      if (ahead.inDays < 1) return '${ahead.inHours} jam lagi';
      return formatDate(local);
    }

    if (diff.inSeconds < 45) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24 && local.day == reference.day) {
      return '${diff.inHours} jam lalu';
    }

    final DateTime yesterday = DateTime(
      reference.year,
      reference.month,
      reference.day - 1,
    );
    final DateTime targetDay = DateTime(local.year, local.month, local.day);
    if (targetDay == yesterday) {
      return 'Kemarin, ${formatTime(local)}';
    }

    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return formatDate(local);
  }
}
