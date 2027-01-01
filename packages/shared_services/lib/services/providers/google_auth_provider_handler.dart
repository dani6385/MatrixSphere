// pacges/shared_services/lib/auth/providers/google_auth_provider_handler.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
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
    try {
      // Pada Flutter Web, gunakan signInWithPopup bawaan Firebase Auth agar
      // tidak bergantung pada GIS One Tap button dari google_sign_in v7.
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile');
        final UserCredential userCredential =
            await _auth.signInWithPopup(provider);
        final User? user = userCredential.user;
        if (user == null) {
          throw Exception('Gagal mendapatkan data pengguna dari Google.');
        }
        return (user: user, email: user.email);
      }

      const String envClientId =
          String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

      final String webClientId =
          (overrideWebClientId?.trim().isNotEmpty ?? false)
              ? overrideWebClientId!.trim()
              : envClientId.trim().isNotEmpty
                  ? envClientId.trim()
                  : defaultWebClientId.trim();

      if (webClientId.isEmpty) {
        throw Exception(
          'serverClientId belum diisi. Masukkan Web client ID (client_type 3).',
        );
      }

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
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        throw const AuthCancelledException();
      }
      rethrow;
    }
  }

  /// Menautkan akun Google ke [FirebaseAuth.currentUser] tanpa mengganti UID.
  Future<({User user, String? email, bool alreadyLinked})> linkWithCurrentUser({
    String? overrideWebClientId,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw StateError('Tidak ada pengguna yang sedang login.');
    }

    final alreadyLinked = currentUser.providerData.any(
      (info) => info.providerId == 'google.com',
    );
    if (alreadyLinked) {
      final googleInfo = currentUser.providerData.firstWhere(
        (info) => info.providerId == 'google.com',
      );
      return (
        user: currentUser,
        email: googleInfo.email ?? currentUser.email,
        alreadyLinked: true,
      );
    }

    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        provider.addScope('profile');
        final userCredential = await currentUser.linkWithPopup(provider);
        final linkedUser = userCredential.user ?? _auth.currentUser;
        if (linkedUser == null) {
          throw Exception('Gagal menautkan akun Google.');
        }
        return (
          user: linkedUser,
          email: linkedUser.email ?? currentUser.email,
          alreadyLinked: false,
        );
      }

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

      final GoogleSignIn signIn = GoogleSignIn.instance;
      await signIn.initialize(serverClientId: webClientId);

      final GoogleSignInAccount googleUser = await signIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await currentUser.linkWithCredential(credential);
      final User linkedUser = userCredential.user ?? _auth.currentUser ?? currentUser;
      return (user: linkedUser, email: googleUser.email, alreadyLinked: false);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthCancelledException();
      }
      throw Exception('Tautkan Google gagal (${e.code}): ${e.description ?? e}');
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
          throw const AuthCancelledException();
        case 'credential-already-in-use':
        case 'email-already-in-use':
          throw Exception(
            'Akun Google ini sudah terhubung dengan akun lain.',
          );
        case 'provider-already-linked':
          return (
            user: currentUser,
            email: currentUser.email,
            alreadyLinked: true,
          );
        default:
          throw Exception(
            'Gagal menautkan Google (${e.code}): ${e.message ?? e.code}',
          );
      }
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}