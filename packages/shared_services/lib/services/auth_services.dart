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
  final FirebaseDatabase _database;
  final UserPasswordAuthProviderHandler userPassword;
  final GoogleAuthProviderHandler google;
  final FacebookAuthProviderHandler facebook;
  final InstagramAuthProviderHandler instagram;
  final WhatsAppAuthProviderHandler whatsapp;
  final PhoneAuthProviderHandler phone;
  final MicrosoftAuthProviderHandler microsoft;
  final TikTokAuthProviderHandler tiktok;

  /// Creates an [AuthService] instance.
  ///
  /// [defaultWebClientId] is only used for Google sign-in and should be provided if you use Google authentication.
  AuthService({
    FirebaseAuth? auth,
    FirebaseDatabase? database,
    // Provider-specific parameters:
    String? defaultWebClientId, // Used only for Google sign-in
  })  : _auth = auth ?? FirebaseAuth.instance,
        _database = database ?? FirebaseDatabase.instance,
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

  DatabaseReference get _usersRef => _database.ref().child('users');
  DatabaseReference get _usernamesRef => _database.ref().child('usernames');

  /// Mengubah username menjadi email terdaftar. Jika input sudah berupa email, dikembalikan langsung.
  Future<String?> resolveEmailFromIdentifier(String usernameOrEmail) async {
    final trimmed = usernameOrEmail.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.contains('@')) {
      return trimmed.toLowerCase();
    }

    final normalizedUsername = trimmed.toLowerCase();

    // Cek node index usernames/<usernameLower> -> { uid, email } (atau legacy String uid).
    // Node `usernames` bersifat `.read: true`, sehingga aman dibaca sebelum login.
    try {
      final usernameSnap = await _usernamesRef.child(normalizedUsername).get();
      if (usernameSnap.exists && usernameSnap.value != null) {
        final raw = usernameSnap.value;
        String? uid;
        String? indexedEmail;
        if (raw is Map) {
          uid = raw['uid']?.toString().trim();
          indexedEmail = raw['email']?.toString().trim().toLowerCase();
        } else {
          uid = raw.toString().trim();
        }

        // Prioritaskan email yang sudah terindeks agar tidak terkena
        // permission-denied saat membaca `users/$uid/email`.
        if (indexedEmail != null && indexedEmail.isNotEmpty) {
          return indexedEmail;
        }

        // Fallback format legacy (hanya String uid) bila sesi berhak membaca `users/$uid`.
        if (uid != null && uid.isNotEmpty) {
          try {
            final userSnap = await _usersRef.child(uid).child('email').get();
            if (userSnap.exists && userSnap.value != null) {
              final email = userSnap.value.toString().trim().toLowerCase();
              if (email.isNotEmpty) return email;
            }
          } catch (_) {
            // Dibatasi RTDB rules (bukan pemilik uid / bukan admin Matrix).
          }
        }
      }
    } catch (_) {
      // Lanjut ke fallback bila lookup node `usernames` gagal.
    }

    // Fallback query ke node users berdasarkan usernameLower.
    // Dibungkus try/catch karena root `users` dibatasi oleh RTDB rules.
    try {
      final querySnap = await _usersRef
          .orderByChild('usernameLower')
          .equalTo(normalizedUsername)
          .limitToFirst(1)
          .get();

      if (querySnap.exists && querySnap.value != null) {
        final map = Map<dynamic, dynamic>.from(querySnap.value as Map);
        final firstUser = Map<dynamic, dynamic>.from(map.values.first as Map);
        final email = firstUser['email']?.toString().trim().toLowerCase();
        if (email != null && email.isNotEmpty) {
          return email;
        }
      }
    } catch (_) {
      // Dibatasi RTDB rules atau index `usernameLower` belum tersedia.
    }

    return null;
  }

  /// Login menggunakan username ATAU email + password.
  Future<User> signInWithUsernameOrEmailPassword({
    required String usernameOrEmail,
    required String password,
  }) async {
    final rawInput = usernameOrEmail.trim();
    final isEmailInput = rawInput.contains('@');

    final resolvedEmail = isEmailInput
        ? rawInput.toLowerCase()
        : await resolveEmailFromIdentifier(rawInput);

    // Jika input username tidak ditemukan di database, anggap belum terdaftar
    if (resolvedEmail == null || resolvedEmail.isEmpty) {
      throw AccountNotRegisteredException(
        method: 'credentials',
        identifier: rawInput,
        email: isEmailInput ? rawInput.toLowerCase() : null,
      );
    }

    try {
      final user = await userPassword.signIn(
        email: resolvedEmail,
        password: password,
      );

      await AuthPrefsService.saveUserSession(
        uid: user.uid,
        name: user.displayName ?? rawInput,
        email: user.email ?? resolvedEmail,
        photoUrl: user.photoURL,
      );

      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw AccountNotRegisteredException(
          method: 'credentials',
          identifier: rawInput,
          email: resolvedEmail,
        );
      }
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        final existsInDb = await checkAccountRegistered(email: resolvedEmail);
        if (!existsInDb) {
          throw AccountNotRegisteredException(
            method: 'credentials',
            identifier: rawInput,
            email: resolvedEmail,
          );
        }
        throw Exception('Password salah.');
      }
      rethrow;
    }
  }

  /// Simpan data profil & mapping username saat registrasi sukses.
  Future<void> saveRegisteredUserProfile({
    required String uid,
    required String fullName,
    required String username,
    required String email,
    required String phone,
    String provider = 'credentials',
  }) async {
    final cleanUsername = username.trim();
    final cleanUsernameLower = cleanUsername.toLowerCase();
    final cleanEmail = email.trim().toLowerCase();

    await _usersRef.child(uid).set({
      'uid': uid,
      'fullName': fullName.trim(),
      'username': cleanUsername,
      'usernameLower': cleanUsernameLower,
      'email': cleanEmail,
      'phone': phone.trim(),
      'provider': provider,
      'updatedAt': ServerValue.timestamp,
    });

    if (cleanUsernameLower.isNotEmpty) {
      await _usernamesRef.child(cleanUsernameLower).set({
        'uid': uid,
        'username': cleanUsernameLower,
        'email': cleanEmail,
        'updatedAt': ServerValue.timestamp,
      });
    }
  }

  Future<User> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = await userPassword.signIn(email: email, password: password);
    await _persistSession(user, fallbackEmail: email.trim());
    return user;
  }

  Future<User> signInWithGoogle({String? overrideWebClientId}) async {
    final result =
        await google.signIn(overrideWebClientId: overrideWebClientId);
    await _persistSession(result.user, fallbackEmail: result.email);
    return result.user;
  }

  /// Menautkan akun Google ke pengguna aktif tanpa mengganti UID,
  /// lalu menyinkronkan status `googleLinked` & `emailVerified` ke RTDB `users/$uid`.
  Future<({User user, String? email, bool alreadyLinked})> linkWithGoogle({
    String? overrideWebClientId,
  }) async {
    final result = await google.linkWithCurrentUser(
      overrideWebClientId: overrideWebClientId,
    );
    try {
      await result.user.reload();
    } catch (_) {}
    final refreshed = _auth.currentUser ?? result.user;
    try {
      await refreshed.getIdToken(true);
    } catch (_) {}

    final updates = <String, Object?>{
      'googleLinked': true,
      if (result.email != null && result.email!.trim().isNotEmpty)
        'googleEmail': result.email!.trim().toLowerCase(),
      'emailVerified': refreshed.emailVerified,
      if (refreshed.emailVerified) 'emailVerifiedAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    };
    await _usersRef.child(refreshed.uid).update(updates);
    await _persistSession(refreshed, fallbackEmail: result.email);
    return (
      user: refreshed,
      email: result.email,
      alreadyLinked: result.alreadyLinked,
    );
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
    final snapshot =
        await ref.orderByChild(field).equalTo(value).limitToFirst(1).get();
    return snapshot.exists;
  }
}

/// Dilempar ketika autentikasi berhasil terverifikasi,
/// namun akun belum terdaftar di database aplikasi.
class AccountNotRegisteredException implements Exception {
  final String message;
  final String? method;
  final String? identifier;
  final String? name;
  final String? email;
  final String? phone;
  final Map<String, dynamic>? extraData;

  const AccountNotRegisteredException({
    this.message = 'Akun belum terdaftar. Silakan lengkapi pendaftaran.',
    this.method,
    this.identifier,
    this.name,
    this.email,
    this.phone,
    this.extraData,
  });

  @override
  String toString() => message;
}
