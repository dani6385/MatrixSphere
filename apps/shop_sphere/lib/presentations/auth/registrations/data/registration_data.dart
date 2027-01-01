import 'package:flutter/foundation.dart';

/// Data model, validator, dan pembuat payload RTDB untuk registrasi akun Shop Sphere.
@immutable
class UserRegistrationPayload {
  final String uid;
  final String email;
  final String username;
  final String displayName;
  final String? phoneNumber;
  final String createdAtIso;

  const UserRegistrationPayload({
    required this.uid,
    required this.email,
    required this.username,
    required this.displayName,
    this.phoneNumber,
    required this.createdAtIso,
  });

  /// Payload terpusat untuk node `users/$uid` (tanpa menggandakan ke `shop_sphere/$uid`).
  Map<String, Object?> toRtdbMap() {
    final cleanPhone = phoneNumber?.trim() ?? '';
    final cleanUsername = RegistrationData.normalizeUsername(username);
    return <String, Object?>{
      'uid': uid,
      'email': email,
      if (cleanUsername.isNotEmpty) 'username': cleanUsername,
      if (cleanUsername.isNotEmpty) 'usernameLower': cleanUsername,
      'displayName': displayName.trim(),
      if (cleanPhone.isNotEmpty) 'phoneNumber': cleanPhone,
      'isActive': true,
      'status': 'buyer',
      'role': 'buyer',
      // Default false selama belum memiliki shopId / empId / matrixEmployeeId.
      'hasShopAccount': false,
      'isShopMember': false,
      'isSellerStaff': false,
      'isMatrixMember': false,
      'joinedAt': createdAtIso,
      'updatedAt': createdAtIso,
      'createdAt': createdAtIso,
    };
  }
}

class RegistrationData {
  const RegistrationData._();

  static const String appBarTitle = 'Daftar Akun Shop Sphere';
  static const String heading = 'Buat Akun Baru';
  static const String subtitle =
      'Daftarkan akun Anda untuk berbelanja di Shop Sphere dan terhubung ke ekosistem Matrix Sphere.';
  static const String termsLabel =
      'Saya menyetujui syarat, ketentuan, dan kebijakan privasi akun.';

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _usernameRegex = RegExp(r'^[a-z0-9._]+$');

  static String normalizeUsername(String? value) {
    return (value ?? '')
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^@+'), '');
  }

  static String? validateUsername(String? value) {
    final username = normalizeUsername(value);
    if (username.isEmpty) return 'Username wajib diisi';
    if (username.length < 3 || username.length > 20) {
      return 'Username harus 3–20 karakter';
    }
    if (!_usernameRegex.hasMatch(username)) {
      return 'Hanya huruf kecil, angka, titik (.), atau garis bawah (_)';
    }
    return null;
  }

  static String? validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama lengkap wajib diisi';
    if (text.length < 3) return 'Nama lengkap minimal 3 karakter';
    return null;
  }

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email wajib diisi';
    if (!_emailRegex.hasMatch(email)) {
      return 'Masukkan format email yang valid';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Kata sandi wajib diisi';
    if (value.length < 6) return 'Kata sandi minimal 6 karakter';
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (value != password) return 'Konfirmasi kata sandi tidak cocok';
    return null;
  }
}
