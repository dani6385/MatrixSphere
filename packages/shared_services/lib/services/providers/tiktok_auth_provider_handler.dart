import 'package:firebase_auth/firebase_auth.dart';

class TikTokAuthProviderHandler {
  final FirebaseAuth _auth;

  TikTokAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  Future<User> signInWithCustomToken(String customToken) async {
    final userCredential = await _auth.signInWithCustomToken(customToken);
    final user = userCredential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal login menggunakan token TikTok.',
      );
    }
    return user;
  }
}