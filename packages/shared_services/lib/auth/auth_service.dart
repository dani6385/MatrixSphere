import 'package:firebase_auth/firebase_auth.dart';
import 'auth_prefs_service.dart';
import 'providers/user_password.dart';
import 'providers/google_auth_provider_handler.dart';
import 'providers/facebook_service_button.dart';
import 'providers/instagram_service_button.dart';
import 'providers/whatsapp_service_button.dart';

class AuthService {
  final FirebaseAuth _auth;
  final GoogleAuthProviderHandler google;
  final FacebookAuthProviderHandler facebook;
  final InstagramAuthProviderHandler instagram;
  final WhatsAppAuthProviderHandler whatsapp;
  final UserPasswordAuthProviderHandler userPassword;

  AuthService({
    FirebaseAuth? auth,
    String? defaultWebClientId,
  })  : _auth = auth ?? FirebaseAuth.instance,
        google = GoogleAuthProviderHandler(
          auth: auth,
          defaultWebClientId: defaultWebClientId ??
              '359008687014-4dopusuard517c1ale40cumspsg7eonm.apps.googleusercontent.com',
        ),
        facebook = FacebookAuthProviderHandler(auth: auth),
        instagram = InstagramAuthProviderHandler(auth: auth),
        whatsapp = WhatsAppAuthProviderHandler(auth: auth),
        userPassword = UserPasswordAuthProviderHandler(auth: auth);

  Future<User> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = await userPassword.signIn(email: email, password: password);
    await _persistSession(user, fallbackEmail: email.trim());
    return user;
  }

  Future<User> signInWithGoogle({String? overrideWebClientId}) async {
    final result = await google.signIn(overrideWebClientId: overrideWebClientId);
    await _persistSession(result.user, fallbackEmail: result.email);
    return result.user;
  }

  Future<User> signInWithFacebook() async {
    final user = await facebook.signIn();
    await _persistSession(user);
    return user;
  }

  Future<User> signInWithInstagramToken(
    String customToken, {
    String? fallbackName,
  }) async {
    final user = await instagram.signInWithCustomToken(customToken);
    await _persistSession(user, fallbackName: fallbackName ?? 'Akun Instagram');
    return user;
  }

  Future<User> signInWithWhatsAppToken(
    String customToken, {
    String? fallbackName,
  }) async {
    final user = await whatsapp.signInWithCustomToken(customToken);
    await _persistSession(user, fallbackName: fallbackName ?? 'Akun WhatsApp');
    return user;
  }

  Future<void> _persistSession(
    User user, {
    String? fallbackName,
    String? fallbackEmail,
  }) async {
    await AuthPrefsService.saveUserSession(
      uid: user.uid,
      name: user.displayName ?? fallbackName ?? 'Pengguna',
      email: user.email ?? fallbackEmail ?? '',
      photoUrl: user.photoURL,
    );
  }

  Future<void> signOut() async {
    await AuthPrefsService.clearSession();
    await google.signOut();
    await facebook.signOut();
    await _auth.signOut();
  }
}