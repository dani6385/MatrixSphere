/// Utilitas normalisasi dan penyamaran (masking) nomor HP Indonesia & email.
class PhoneFormatter {
  PhoneFormatter._();

  /// Membersihkan karakter non-angka kecuali awalan `+`.
  static String strip(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final bool hasPlus = trimmed.startsWith('+');
    final String digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    return hasPlus ? '+$digits' : digits;
  }

  /// Menormalisasi nomor HP Indonesia menjadi format E.164 (`+628...`).
  static String normalizeIndonesia(String raw) {
    final String cleaned = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return '';
    if (cleaned.startsWith('+62')) return cleaned;
    if (cleaned.startsWith('62')) return '+$cleaned';
    if (cleaned.startsWith('0')) return '+62${cleaned.substring(1)}';
    if (cleaned.startsWith('8')) return '+62$cleaned';
    return cleaned.startsWith('+') ? cleaned : '+$cleaned';
  }

  /// Alias lebih eksplisit untuk [normalizeIndonesia] (`+628...`).
  static String toInternational(String raw) => normalizeIndonesia(raw);

  /// Mengubah nomor HP Indonesia ke format lokal (`08...`).
  static String toLocal08(String raw) {
    final String cleaned = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return '';
    if (cleaned.startsWith('+62')) return '0${cleaned.substring(3)}';
    if (cleaned.startsWith('62')) return '0${cleaned.substring(2)}';
    if (cleaned.startsWith('8')) return '0$cleaned';
    return cleaned;
  }

  /// Menghasilkan digit saja berawalan `62` untuk URL WhatsApp (`wa.me/628...`).
  static String toWhatsAppNumber(String raw) {
    final String normalized = normalizeIndonesia(raw);
    return normalized.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// Menyamarkan nomor HP: `081234567890` -> `0812****7890`.
  static String maskPhone(
    String raw, {
    int visibleStart = 4,
    int visibleEnd = 4,
    String maskChar = '*',
  }) {
    final String cleaned = raw.trim();
    if (cleaned.length <= visibleStart + visibleEnd) {
      return cleaned;
    }
    final String start = cleaned.substring(0, visibleStart);
    final String end = cleaned.substring(cleaned.length - visibleEnd);
    final int maskLength = cleaned.length - visibleStart - visibleEnd;
    return '$start${maskChar * maskLength}$end';
  }

  /// Menyamarkan email: `daninurjaman@gmail.com` -> `da***@gmail.com`.
  static String maskEmail(String raw) {
    final String trimmed = raw.trim();
    final int atIndex = trimmed.indexOf('@');
    if (atIndex <= 0) return trimmed;

    final String local = trimmed.substring(0, atIndex);
    final String domain = trimmed.substring(atIndex);
    if (local.length <= 2) {
      return '${local[0]}***$domain';
    }
    return '${local.substring(0, 2)}***$domain';
  }
}
