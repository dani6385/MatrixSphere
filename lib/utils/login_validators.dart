class LoginValidators {
  static String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!text.contains('@')) {
      return 'Format email belum valid';
    }
    return null;
  }

  static String? validatePassword(String? value, {int minLength = 6}) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < minLength) {
      return 'Minimal $minLength karakter';
    }
    return null;
  }
}