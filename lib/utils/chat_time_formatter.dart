class ChatTimeFormatter {
  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

  static String formatThreadTime(int timestampMs) {
    if (timestampMs <= 0) return '';

    final DateTime date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final DateTime now = DateTime.now();

    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime targetDay = DateTime(date.year, date.month, date.day);
    final int dayDiff = today.difference(targetDay).inDays;

    if (dayDiff == 0) {
      return '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
    }
    if (dayDiff == 1) {
      return 'Kemarin';
    }
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';
  }
}