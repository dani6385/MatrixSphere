/// Utilitas string umum untuk tampilan, inisial avatar, dan slug.
class StringHelper {
  StringHelper._();

  /// Menghasilkan inisial dari nama, contoh: `"Dani Nurjaman"` -> `"DN"`.
  static String initials(
    String raw, {
    int maxLetters = 2,
    String fallback = '?',
  }) {
    final List<String> words = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return fallback;

    if (words.length == 1) {
      final String word = words.first;
      final int take = word.length < maxLetters ? word.length : maxLetters;
      return word.substring(0, take).toUpperCase();
    }

    final StringBuffer buffer = StringBuffer();
    for (final word in words) {
      if (buffer.length >= maxLetters) break;
      buffer.write(word[0].toUpperCase());
    }
    return buffer.toString();
  }

  /// Mengubah teks menjadi slug URL-friendly: `"Toko Maju Jaya!"` -> `"toko-maju-jaya"`.
  static String slugify(String raw, {String separator = '-'}) {
    final String lower = raw.trim().toLowerCase();
    if (lower.isEmpty) return '';
    return lower
        .replaceAll(RegExp(r'[^a-z0-9]+'), separator)
        .replaceAll(RegExp('^$separator+|$separator+\$'), '');
  }

  /// Mengkapitalisasi huruf pertama saja.
  static String capitalize(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }

  /// Mengkapitalisasi huruf pertama setiap kata.
  static String capitalizeWords(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  /// Memotong teks panjang dengan [ellipsis] jika melebihi [maxLength].
  static String truncate(
    String raw,
    int maxLength, {
    String ellipsis = '...',
  }) {
    final String trimmed = raw.trim();
    if (maxLength <= 0 || trimmed.length <= maxLength) return trimmed;
    if (maxLength <= ellipsis.length) return trimmed.substring(0, maxLength);
    return '${trimmed.substring(0, maxLength - ellipsis.length).trimRight()}$ellipsis';
  }
}
