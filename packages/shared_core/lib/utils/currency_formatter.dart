/// Pemformat mata uang Rupiah dan angka ringkas tanpa ketergantungan eksternal.
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Memformat angka menjadi format Rupiah, contoh: `Rp 125.000`.
  /// Set [withSymbol] ke `false` bila hanya ingin angka berpemisah titik.
  static String formatRupiah(
    num value, {
    bool withSymbol = true,
    String symbol = 'Rp ',
    int decimalDigits = 0,
  }) {
    final bool isNegative = value < 0;
    final num absValue = value.abs();
    final String formatted = formatNumber(absValue, decimalDigits: decimalDigits);
    final String sign = isNegative ? '-' : '';
    return withSymbol ? '$sign$symbol$formatted' : '$sign$formatted';
  }

  /// Memformat angka dengan pemisah ribuan titik dan desimal koma (gaya ID).
  static String formatNumber(num value, {int decimalDigits = 0}) {
    final bool isNegative = value < 0;
    final String fixed = value.abs().toStringAsFixed(decimalDigits);
    final List<String> parts = fixed.split('.');
    final String intPart = parts[0];
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < intPart.length; i++) {
      final int remaining = intPart.length - i;
      buffer.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }

    final String prefix = isNegative ? '-' : '';
    if (decimalDigits > 0 && parts.length > 1) {
      return '$prefix${buffer.toString()},${parts[1]}';
    }
    return '$prefix${buffer.toString()}';
  }

  /// Memformat angka besar menjadi ringkas, contoh: `1,2 rb`, `2,5 jt`, `1,1 M`.
  static String formatCompact(num value, {bool withSymbol = false}) {
    final bool isNegative = value < 0;
    final double absValue = value.abs().toDouble();

    String body;
    if (absValue >= 1000000000000) {
      body = '${_trimDecimal(absValue / 1000000000000)} T';
    } else if (absValue >= 1000000000) {
      body = '${_trimDecimal(absValue / 1000000000)} M';
    } else if (absValue >= 1000000) {
      body = '${_trimDecimal(absValue / 1000000)} jt';
    } else if (absValue >= 1000) {
      body = '${_trimDecimal(absValue / 1000)} rb';
    } else {
      body = absValue.round().toString();
    }

    final String sign = isNegative ? '-' : '';
    return withSymbol ? '${sign}Rp $body' : '$sign$body';
  }

  /// Mengambil hanya digit dari string nominal (misal `"Rp 125.000"` -> `125000`).
  static int parseDigits(String raw, {int fallback = 0}) {
    final String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return fallback;
    final bool isNegative = raw.trimLeft().startsWith('-');
    final int? parsed = int.tryParse(digits);
    if (parsed == null) return fallback;
    return isNegative ? -parsed : parsed;
  }

  static String _trimDecimal(double value) {
    final String fixed = value.toStringAsFixed(1);
    if (fixed.endsWith('.0')) {
      return fixed.substring(0, fixed.length - 2);
    }
    return fixed.replaceAll('.', ',');
  }
}
