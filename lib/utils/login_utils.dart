import 'package:flutter/material.dart';

class LoginUtils {
  static String normalizePhone(String countryCode, String rawInput) {
    final cleaned = rawInput.trim().replaceFirst(RegExp(r'^0+'), '');
    return '$countryCode$cleaned';
  }

  static String? validatePhone(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Masukkan nomor HP Anda';
    if (!RegExp(r'^[0-9]{8,13}$').hasMatch(text)) {
      return 'Format nomor HP tidak valid';
    }
    return null;
  }

  static String? validateUserOrEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'User atau email wajib diisi';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi';
    if (value.length < 6) return 'Password minimal 6 karakter';
    return null;
  }

  static void showSnackBar(
    BuildContext context,
    String message, {
    Color backgroundColor = const Color(0xFF4A3678),
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          content: Text(message),
        ),
      );
  }
}