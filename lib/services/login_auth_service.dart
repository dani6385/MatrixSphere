// matrixsphere/lib/services/login_auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class LoginAuthService {
  final AuthService _authService;
  final FirebaseAuth _firebaseAuth;
  final GoogleAuthProviderHandler _googleHandler;

  LoginAuthService({
    AuthService? authService,
    FirebaseAuth? firebaseAuth,
    GoogleAuthProviderHandler? googleHandler,
  })  : _authService = authService ?? AuthService(),
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _googleHandler = googleHandler ??
            GoogleAuthProviderHandler(
              auth: firebaseAuth ?? FirebaseAuth.instance,
            );

  Future<User> signInEmailPassword({
    required String email,
    required String password,
    Future<User?> Function(String identifier, String password)? customHandler,
  }) async {
    if (customHandler != null) {
      final user = await customHandler(email, password);
      if (user == null) {
        throw Exception('Data pengguna tidak ditemukan setelah login.');
      }
      return user;
    }

    try {
      return await _authService.signInWithEmailPassword(
        email: email,
        password: password,
      );
    } catch (_) {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Data pengguna tidak ditemukan setelah login.');
      }
      return user;
    }
  }
Future<User> signInGoogle({
    Future<User?> Function()? customHandler,
  }) async {
    if (customHandler != null) {
      final user = await customHandler();
      if (user == null) {
        throw Exception('Data pengguna Google tidak ditemukan.');
      }
      return user;
    }

    final result = await _googleHandler.signIn();
    return result.user;
  }
}