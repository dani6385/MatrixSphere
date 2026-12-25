import 'package:firebase_auth/firebase_auth.dart';

class MicrosoftAuthProviderHandler {
  final FirebaseAuth _auth;

  MicrosoftAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  Future<User> signIn({
    List<String> scopes = const ['email', 'openid', 'profile'],
    String? tenantId,
  }) async {
    final provider = OAuthProvider('microsoft.com');
    for (final scope in scopes) {
      provider.addScope(scope);
    }
    if (tenantId != null && tenantId.isNotEmpty) {
      provider.setCustomParameters({'tenant': tenantId});
    }

    final userCredential = await _auth.signInWithProvider(provider);
    final user = userCredential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal login dengan akun Microsoft.',
      );
    }
    return user;
  }
}