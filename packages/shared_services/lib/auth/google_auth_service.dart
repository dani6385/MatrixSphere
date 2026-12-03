import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInCancelledException implements Exception {
  const GoogleSignInCancelledException();
}

class GoogleAuthService {
  final FirebaseAuth _auth;
  final String defaultWebClientId;

  GoogleAuthService({
    FirebaseAuth? auth,
    this.defaultWebClientId =
        '359008687014-4dopusuard517c1ale40cumspsg7eonm.apps.googleusercontent.com',
  }) : _auth = auth ?? FirebaseAuth.instance;

  Future<User> signInWithGoogle({String? overrideWebClientId}) async {
    const String envClientId =
        String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

    final String webClientId = (overrideWebClientId?.trim().isNotEmpty ?? false)
        ? overrideWebClientId!.trim()
        : envClientId.trim().isNotEmpty
            ? envClientId.trim()
            : defaultWebClientId.trim();

    if (webClientId.isEmpty || webClientId.startsWith('GANTI_DENGAN_')) {
      throw Exception(
        'serverClientId belum diisi. Masukkan Web client ID (client_type 3).',
      );
    }

    try {
      final GoogleSignIn signIn = GoogleSignIn.instance;
      await signIn.initialize(serverClientId: webClientId);

      final GoogleSignInAccount googleUser = await signIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user == null) {
        throw Exception('Gagal mendapatkan data pengguna dari Google.');
      }

      return user;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleSignInCancelledException();
      }
      throw Exception('Login Google gagal (${e.code}): ${e.description ?? e}');
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
}