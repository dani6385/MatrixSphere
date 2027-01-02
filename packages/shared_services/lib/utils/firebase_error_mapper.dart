import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/services/auth_exceptions.dart';

/// Mengubah error Firebase Auth, RTDB, timeout, dan error umum menjadi
/// pesan bahasa Indonesia yang mudah dipahami pengguna.
class FirebaseErrorMapper {
  FirebaseErrorMapper._();

  /// Mengonversi [error] menjadi pesan ringkas ramah pengguna.
  static String toMessage(
    Object? error, {
    String fallback = 'Terjadi kesalahan. Silakan coba lagi.',
  }) {
    if (error == null) return fallback;
    if (error is AuthCancelledException) {
      return 'Proses masuk dibatalkan.';
    }
    if (error is TimeoutException) {
      return 'Waktu koneksi habis. Periksa jaringan internet Anda.';
    }
    if (error is FirebaseAuthException) {
      return _mapAuthCode(error.code, error.message, fallback);
    }
    if (error is FirebaseException) {
      return _mapFirebaseCode(error.code, error.message, fallback);
    }

    final String raw = error.toString().trim();
    if (raw.isEmpty) return fallback;
    if (raw.toLowerCase().contains('permission-denied') ||
        raw.toLowerCase().contains('permission_denied')) {
      return 'Akses ditolak. Akun Anda tidak memiliki izin untuk aksi ini.';
    }
    if (raw.toLowerCase().contains('network') ||
        raw.toLowerCase().contains('socketexception')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
    }
    return raw.replaceFirst(RegExp(r'^Exception:\s*'), '');
  }

  static String _mapAuthCode(
    String code,
    String? message,
    String fallback,
  ) {
    switch (code.toLowerCase()) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini sedang dinonaktifkan oleh administrator.';
      case 'user-not-found':
        return 'Akun tidak ditemukan. Periksa kembali email atau username Anda.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email/username atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'operation-not-allowed':
        return 'Metode login ini belum diaktifkan di server.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.';
      case 'network-request-failed':
        return 'Gagal terhubung ke server. Periksa koneksi internet Anda.';
      case 'requires-recent-login':
        return 'Demi keamanan, silakan masuk ulang lalu coba kembali.';
      case 'invalid-verification-code':
        return 'Kode OTP salah. Periksa kembali SMS yang masuk.';
      case 'invalid-verification-id':
      case 'session-expired':
        return 'Sesi verifikasi OTP sudah kedaluwarsa. Minta kode baru.';
      case 'invalid-phone-number':
        return 'Nomor HP tidak valid. Gunakan format +628... atau 08...';
      case 'account-exists-with-different-credential':
        return 'Email sudah terhubung dengan metode login lain.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-cancelled':
        return 'Proses login dibatalkan.';
      case 'popup-blocked':
        return 'Popup login diblokir browser. Izinkan popup lalu coba lagi.';
      default:
        return (message != null && message.trim().isNotEmpty)
            ? message.trim()
            : fallback;
    }
  }

  static String _mapFirebaseCode(
    String code,
    String? message,
    String fallback,
  ) {
    switch (code.toLowerCase()) {
      case 'permission-denied':
      case 'permission_denied':
        return 'Akses ditolak. Akun Anda tidak memiliki izin.';
      case 'unavailable':
      case 'disconnected':
      case 'network-error':
        return 'Layanan sedang tidak terjangkau. Periksa koneksi internet Anda.';
      case 'deadline-exceeded':
        return 'Waktu tunggu server habis. Silakan coba lagi.';
      case 'not-found':
        return 'Data yang diminta tidak ditemukan.';
      case 'already-exists':
        return 'Data sudah ada.';
      case 'unauthenticated':
        return 'Sesi login Anda berakhir. Silakan masuk kembali.';
      case 'cancelled':
      case 'canceled':
        return 'Permintaan dibatalkan.';
      case 'quota-exceeded':
      case 'resource-exhausted':
        return 'Batas kuota server tercapai. Coba beberapa saat lagi.';
      default:
        return (message != null && message.trim().isNotEmpty)
            ? message.trim()
            : fallback;
    }
  }
}
