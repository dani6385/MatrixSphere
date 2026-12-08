import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'auth_prefs_service.dart';
import 'providers/user_password.dart';
import 'providers/google_auth_provider_handler.dart';
import 'providers/facebook_auth_provider_handler.dart';
import 'providers/instagram_auth_provider_handler.dart';
import 'providers/whatsapp_auth_provider_handler.dart';
import 'providers/phone_auth_provider_handler.dart';
import 'providers/microsoft_auth_provider_handler.dart';
import 'providers/tiktok_auth_provider_handler.dart';

class AuthService {
  final FirebaseAuth _auth;
  final GoogleAuthProviderHandler google;
  final FacebookAuthProviderHandler facebook;
  final InstagramAuthProviderHandler instagram;
  final WhatsAppAuthProviderHandler whatsapp;
  final UserPasswordAuthProviderHandler userPassword;
  final PhoneAuthProviderHandler phone;
  final MicrosoftAuthProviderHandler microsoft;
  final TikTokAuthProviderHandler tiktok;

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
        userPassword = UserPasswordAuthProviderHandler(auth: auth),
        phone = PhoneAuthProviderHandler(auth: auth),
        microsoft = MicrosoftAuthProviderHandler(auth: auth),
        tiktok = TikTokAuthProviderHandler(auth: auth);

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

  Future<User> signInWithMicrosoft({String? tenantId}) async {
    final user = await microsoft.signIn(tenantId: tenantId);
    await _persistSession(user, fallbackName: 'Akun Microsoft');
    return user;
  }

  /// Langkah 1 Login Phone: Kirim SMS OTP
  Future<String> sendPhoneOtp({
    required String phoneNumber,
    void Function(User user)? onAutoVerified,
  }) {
    return phone.sendOtp(
      phoneNumber: phoneNumber,
      onAutoVerified: (credential) async {
        final user = credential.user;
        if (user != null) {
          await _persistSession(
            user,
            fallbackName: user.phoneNumber ?? phoneNumber,
            fallbackEmail: user.phoneNumber ?? phoneNumber,
          );
          onAutoVerified?.call(user);
        }
      },
    );
  }

  /// Langkah 2 Login Phone: Verifikasi kode OTP
  Future<User> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final user = await phone.verifyOtp(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    await _persistSession(
      user,
      fallbackName: user.phoneNumber ?? 'Pengguna HP',
      fallbackEmail: user.phoneNumber ?? '',
    );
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

  Future<User> signInWithTikTokToken(
    String customToken, {
    String? fallbackName,
  }) async {
    final user = await tiktok.signInWithCustomToken(customToken);
    await _persistSession(user, fallbackName: fallbackName ?? 'Akun TikTok');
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
      email: user.email ?? user.phoneNumber ?? fallbackEmail ?? '',
      photoUrl: user.photoURL,
    );
  }

  Future<void> signOut() async {
    await AuthPrefsService.clearSession();
    await google.signOut();
    await facebook.signOut();
    await _auth.signOut();
  }
  Future<bool> checkAccountRegistered({
    String? uid,
    String? username,
    String? email,
    String? phone,
  }) async {
    final usersRef = FirebaseDatabase.instance.ref().child('users');

    if (uid != null && uid.trim().isNotEmpty) {
      final uidSnap = await usersRef.child(uid.trim()).get();
      if (uidSnap.exists) return true;
    }

    if (email != null && email.trim().isNotEmpty) {
      if (await _isChildValueExists(
        usersRef,
        field: 'email',
        value: email.trim().toLowerCase(),
      )) {
        return true;
      }
    }

    if (username != null && username.trim().isNotEmpty) {
      if (await _isChildValueExists(
        usersRef,
        field: 'username',
        value: username.trim(),
      )) {
        return true;
      }
    }

    if (phone != null && phone.trim().isNotEmpty) {
      if (await _isChildValueExists(
        usersRef,
        field: 'phone',
        value: phone.trim(),
      )) {
        return true;
      }
    }

    return false;
  }

  Future<bool> _isChildValueExists(
    DatabaseReference ref, {
    required String field,
    required String value,
  }) async {
    final snapshot = await ref
        .orderByChild(field)
        .equalTo(value)
        .limitToFirst(1)
        .get();
    return snapshot.exists;
  }
}