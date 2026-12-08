import 'package:firebase_auth/firebase_auth.dart';

class WhatsAppAuthProviderHandler {
  final FirebaseAuth _auth;

  WhatsAppAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  /// Masuk ke Firebase Auth memakai custom token hasil verifikasi OTP WhatsApp
  Future<User> signInWithCustomToken(String customToken) async {
    if (customToken.trim().isEmpty) {
      throw Exception('Token verifikasi WhatsApp tidak valid.');
    }

    final UserCredential userCredential =
        await _auth.signInWithCustomToken(customToken.trim());
    final User? user = userCredential.user;

    if (user == null) {
      throw Exception('Gagal masuk ke Firebase menggunakan token WhatsApp.');
    }

    return user;
  }
}