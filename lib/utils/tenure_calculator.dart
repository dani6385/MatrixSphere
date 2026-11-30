// lib/utils/tenure_calculator.dart
class TenureCalculator {
  static String calculate(DateTime startDate, {DateTime? referenceDate}) {
    final DateTime now = referenceDate ?? DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    if (startDate.isAfter(today)) {
      final int daysUntil = startDate.difference(today).inDays;
      return 'Mulai dalam $daysUntil hari';
    }

    int years = today.year - startDate.year;
    int months = today.month - startDate.month;
    int days = today.day - startDate.day;

    if (days < 0) {
      months -= 1;
      final DateTime prevMonth = DateTime(today.year, today.month, 0);
      days += prevMonth.day;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    final List<String> parts = <String>[];
    if (years > 0) parts.add('$years tahun');
    if (months > 0) parts.add('$months bulan');
    if (days > 0 || parts.isEmpty) parts.add('$days hari');

    return parts.join(' ');
  }

  String formatDateToIso(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  DateTime? parseIsoDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final List<String> parts = raw.trim().split('-');
    if (parts.length != 3) return null;
    final int? y = int.tryParse(parts[0]);
    final int? m = int.tryParse(parts[1]);
    final int? d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  String formatIndonesianDate(DateTime date) {
    const List<String> months = <String>[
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
