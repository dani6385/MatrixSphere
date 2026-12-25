import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import '../auth_exceptions.dart';

class FacebookAuthProviderHandler {
  final FirebaseAuth _auth;

  FacebookAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  Future<User> signIn() async {
    final LoginResult result = await FacebookAuth.instance.login(
      permissions: ['email', 'public_profile'],
    );

    if (result.status == LoginStatus.cancelled) {
      throw const AuthCancelledException();
    }

    if (result.status != LoginStatus.success || result.accessToken == null) {
      throw Exception(
        'Login Facebook gagal: ${result.message ?? result.status.name}',
      );
    }

    final OAuthCredential credential =
        FacebookAuthProvider.credential(result.accessToken!.tokenString);

    final UserCredential userCredential =
        await _auth.signInWithCredential(credential);
    final User? user = userCredential.user;

    if (user == null) {
      throw Exception('Gagal mendapatkan data pengguna dari Facebook.');
    }

    return user;
  }

  Future<void> signOut() async {
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
  }
}