import 'package:firebase_auth/firebase_auth.dart';

class UserPasswordAuthProviderHandler {
  final FirebaseAuth _auth;

  UserPasswordAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;

    if (user == null) {
      throw Exception('Gagal memuat profil pengguna Firebase.');
    }

    return user;
  }
}