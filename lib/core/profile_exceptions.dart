import 'package:firebase_core/firebase_core.dart';

class ProfileErrorMapper {
  ProfileErrorMapper._();

  static String fromError(Object error, {required String uid}) {
    if (error is FirebaseException) {
      final isPermDenied = error.code == 'permission-denied' ||
          (error.message?.toLowerCase().contains('permission denied') ?? false);
      if (isPermDenied) {
        return 'Akses profil ditolak oleh aturan RTDB untuk UID "$uid".';
      }
      return 'Gagal memuat profil dari RTDB: ${error.message ?? error.code}';
    }

    final raw = error.toString();
    if (raw.toLowerCase().contains('permission denied')) {
      return 'Akses profil ditolak oleh aturan RTDB untuk UID "$uid".';
    }
    return 'Gagal memuat profil dari RTDB: $raw';
  }
}