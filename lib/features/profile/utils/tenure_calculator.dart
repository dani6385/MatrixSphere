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
}