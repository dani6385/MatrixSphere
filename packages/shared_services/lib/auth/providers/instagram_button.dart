import 'package:firebase_auth/firebase_auth.dart';

class InstagramAuthProviderHandler {
  final FirebaseAuth _auth;

  InstagramAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  /// Masuk ke Firebase Auth memakai custom token hasil verifikasi OAuth Instagram
  Future<User> signInWithCustomToken(String customToken) async {
    if (customToken.trim().isEmpty) {
      throw Exception('Token Instagram tidak valid.');
    }

    final UserCredential userCredential =
        await _auth.signInWithCustomToken(customToken.trim());
    final User? user = userCredential.user;

    if (user == null) {
      throw Exception('Gagal masuk ke Firebase menggunakan token Instagram.');
    }

    return user;
  }
}