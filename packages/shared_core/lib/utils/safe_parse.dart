/// Utilitas parsing aman untuk payload Firebase RTDB / JSON dinamis.
///
/// Mencegah crash akibat perbedaan tipe (`int` vs `double` vs `String` vs `null`
/// atau `Map<Object?, Object?>` vs `Map<String, dynamic>`).
class SafeParse {
  SafeParse._();

  /// Konversi aman ke `int`.
  static int asInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final String trimmed = value.trim();
      if (trimmed.isEmpty) return fallback;
      final int? direct = int.tryParse(trimmed);
      if (direct != null) return direct;
      final double? asDbl = double.tryParse(trimmed.replaceAll(',', '.'));
      if (asDbl != null) return asDbl.toInt();
    }
    if (value is bool) return value ? 1 : 0;
    return fallback;
  }

  /// Konversi aman ke `double`.
  static double asDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) {
      final String trimmed = value.trim().replaceAll(',', '.');
      if (trimmed.isEmpty) return fallback;
      return double.tryParse(trimmed) ?? fallback;
    }
    return fallback;
  }

  /// Konversi aman ke `num`.
  static num asNum(dynamic value, {num fallback = 0}) {
    if (value == null) return fallback;
    if (value is num) return value;
    if (value is String) {
      final String trimmed = value.trim().replaceAll(',', '.');
      if (trimmed.isEmpty) return fallback;
      return num.tryParse(trimmed) ?? fallback;
    }
    return fallback;
  }

  /// Konversi aman ke `bool` (mendukung `'true'`, `'1'`, `1`, `'yes'`, dll.).
  static bool asBool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case 'true':
        case '1':
        case 'yes':
        case 'y':
        case 'aktif':
        case 'on':
          return true;
        case 'false':
        case '0':
        case 'no':
        case 'n':
        case 'off':
          return false;
      }
    }
    return fallback;
  }

  /// Konversi aman ke `String` yang sudah di-trim.
  static String asString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final String text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  /// Mengambil timestamp dalam milidetik (epoch ms).
  /// Mendukung nilai detik (10 digit), milidetik (13 digit), dan string ISO-8601.
  static int? asTimestampMs(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.millisecondsSinceEpoch;
    if (value is num) {
      final int raw = value.toInt();
      if (raw <= 0) return null;
      return raw < 100000000000 ? raw * 1000 : raw;
    }
    if (value is String) {
      final String trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final int? numeric = int.tryParse(trimmed);
      if (numeric != null && numeric > 0) {
        return numeric < 100000000000 ? numeric * 1000 : numeric;
      }
      final DateTime? iso = DateTime.tryParse(trimmed);
      return iso?.millisecondsSinceEpoch;
    }
    return null;
  }

  /// Konversi aman ke `DateTime` lokal (atau `null` jika tidak valid).
  static DateTime? asDateTime(dynamic value) {
    final int? ms = asTimestampMs(value);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
  }

  /// Konversi aman `Map<Object?, Object?>` (umum dari RTDB) menjadi
  /// `Map<String, dynamic>`.
  static Map<String, dynamic> asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return <String, dynamic>{};
  }

  /// Konversi aman `List` / `Map` (array numerik RTDB) ke `List<dynamic>`.
  static List<dynamic> asList(dynamic value) {
    if (value is List) return List<dynamic>.from(value);
    if (value is Map) return value.values.toList();
    return <dynamic>[];
  }
}
