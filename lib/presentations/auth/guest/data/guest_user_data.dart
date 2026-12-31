import 'package:flutter/foundation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

/// Data model, validator, dan payload RTDB untuk akun tamu (anonymous sign-in)
/// pada seluruh aplikasi ekosistem Matrix Sphere.
@immutable
class GuestUserPayload {
  final String uid;
  final String displayName;
  final String? phoneNumber;
  final String createdAtIso;

  const GuestUserPayload({
    required this.uid,
    required this.displayName,
    this.phoneNumber,
    required this.createdAtIso,
  });

  /// Payload default buyer yang aman dan sesuai `database.rules.json`
  /// agar penulisan awal `users/$uid` berhasil saat `signInAnonymously()`.
  Map<String, Object?> toRtdbMap() {
    final cleanName = displayName.trim();
    final cleanPhone = phoneNumber?.trim() ?? '';

    return <String, Object?>{
      'uid': uid,
      'email': '',
      'displayName': cleanName.isEmpty ? 'Tamu Shop Sphere' : cleanName,
      if (cleanPhone.isNotEmpty) 'phoneNumber': cleanPhone,
      'isAnonymous': true,
      'isActive': true,
      'status': 'buyer',
      'role': 'buyer',
      'hasShopAccount': false,
      'isShopMember': false,
      'isSellerStaff': false,
      'isMatrixMember': false,
      'roles': <String, Object?>{
        'isBuyer': true,
        'isShopMember': false,
        'isSeller': false,
        'isMatrixMember': false,
      },
      'joinedAt': createdAtIso,
      'updatedAt': createdAtIso,
      'createdAt': createdAtIso,
    };
  }
}

class GuestUserData {
  const GuestUserData._();

  static const String routePath = AppRoutes.guestUser;
  static const String appBarTitle = 'Masuk sebagai Tamu';
  static const String heading = 'Akses Tamu';
  static const String subtitle =
      'Sesi tamu menggunakan autentikasi anonim Firebase agar data profil awal '
      'dan telemetri dapat ditulis dengan aman ke Realtime Database.';
  static const String infoNotice =
      'Akun tamu memiliki UID Firebase aktif dan dapat ditingkatkan menjadi '
      'akun email kapan saja melalui pendaftaran di Shop Sphere.';

  static String? validateDisplayName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null; // Opsional
    if (text.length < 2) return 'Nama panggilan minimal 2 karakter';
    return null;
  }

  static String? validatePhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null; // Opsional
    if (digits.length < 9 || digits.length > 15) {
      return 'Nomor telepon harus 9–15 digit';
    }
    return null;
  }
}
