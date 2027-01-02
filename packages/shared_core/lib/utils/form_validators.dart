import 'currency_formatter.dart';

/// Kumpulan validator form standar berbahasa Indonesia untuk `TextFormField`.
class FormValidators {
  FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _usernameRegex = RegExp(r'^[a-z0-9._]{3,24}$');
  static final RegExp _idPhoneRegex = RegExp(r'^(\+62|62|0)8[1-9][0-9]{6,11}$');

  /// Memastikan input tidak kosong.
  static String? required(String? value, {String label = 'Field ini'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  /// Memvalidasi format email.
  static String? email(String? value, {bool allowEmpty = false}) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return allowEmpty ? null : 'Email wajib diisi';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Memvalidasi username: 3–24 karakter (`a-z`, `0-9`, `.`, `_`).
  static String? username(String? value, {bool allowEmpty = false}) {
    final String normalized = value?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) {
      return allowEmpty ? null : 'Username wajib diisi';
    }
    if (!_usernameRegex.hasMatch(normalized)) {
      return 'Username 3-24 karakter (huruf kecil, angka, titik, underscore)';
    }
    return null;
  }

  /// Memvalidasi kata sandi (default minimal 6 karakter; opsional kuat).
  static String? password(
    String? value, {
    int minLength = 6,
    bool requireStrong = false,
  }) {
    final String raw = value ?? '';
    if (raw.isEmpty) return 'Password wajib diisi';
    if (raw.length < minLength) {
      return 'Password minimal $minLength karakter';
    }
    if (requireStrong) {
      final bool hasUpper = RegExp(r'[A-Z]').hasMatch(raw);
      final bool hasLower = RegExp(r'[a-z]').hasMatch(raw);
      final bool hasDigit = RegExp(r'[0-9]').hasMatch(raw);
      if (!hasUpper || !hasLower || !hasDigit) {
        return 'Password harus mengandung huruf besar, kecil, dan angka';
      }
    }
    return null;
  }

  /// Memastikan konfirmasi kata sandi sama dengan [original].
  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) return 'Konfirmasi password wajib diisi';
    if (value != original) return 'Konfirmasi password tidak cocok';
    return null;
  }

  /// Memvalidasi nomor HP Indonesia (`08...`, `628...`, atau `+628...`).
  static String? phoneIndonesia(String? value, {bool allowEmpty = false}) {
    final String cleaned = (value ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.isEmpty) {
      return allowEmpty ? null : 'Nomor HP wajib diisi';
    }
    if (!_idPhoneRegex.hasMatch(cleaned)) {
      return 'Format nomor HP Indonesia tidak valid';
    }
    return null;
  }

  /// Memvalidasi nominal uang minimal.
  static String? minAmount(
    String? value, {
    int min = 1,
    String label = 'Nominal',
  }) {
    final String raw = value?.trim() ?? '';
    if (raw.isEmpty) return '$label wajib diisi';
    final int amount = CurrencyFormatter.parseDigits(raw, fallback: -1);
    if (amount < min) {
      return '$label minimal ${CurrencyFormatter.formatRupiah(min)}';
    }
    return null;
  }

  /// Memvalidasi rentang nominal uang (`min` s.d. `max`).
  static String? amountRange(
    String? value, {
    required int min,
    required int max,
    String label = 'Nominal',
  }) {
    final String? minError = minAmount(value, min: min, label: label);
    if (minError != null) return minError;
    final int amount = CurrencyFormatter.parseDigits(value ?? '');
    if (amount > max) {
      return '$label maksimal ${CurrencyFormatter.formatRupiah(max)}';
    }
    return null;
  }

  /// Memvalidasi URL `http://` atau `https://`.
  static String? url(String? value, {bool allowEmpty = false}) {
    final String trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return allowEmpty ? null : 'URL wajib diisi';
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'URL harus diawali http:// atau https://';
    }
    return null;
  }
}
