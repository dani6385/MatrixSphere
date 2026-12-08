// pacges/shared_services/lib/auth/providers/google_auth_provider_handler.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../auth_exceptions.dart';

class GoogleAuthProviderHandler {
  final FirebaseAuth _auth;
  final String defaultWebClientId;

  GoogleAuthProviderHandler({
    FirebaseAuth? auth,
    this.defaultWebClientId =
        '359008687014-4dopusuard517c1ale40cumspsg7eonm.apps.googleusercontent.com',
  }) : _auth = auth ?? FirebaseAuth.instance;

  Future<({User user, String? email})> signIn({
    String? overrideWebClientId,
  }) async {
    const String envClientId =
        String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

    final String webClientId = (overrideWebClientId?.trim().isNotEmpty ?? false)
        ? overrideWebClientId!.trim()
        : envClientId.trim().isNotEmpty
            ? envClientId.trim()
            : defaultWebClientId.trim();

    if (webClientId.isEmpty) {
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

      return (user: user, email: googleUser.email);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthCancelledException();
      }
      throw Exception('Login Google gagal (${e.code}): ${e.description ?? e}');
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}