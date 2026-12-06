import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';
import '../../services/login_auth_service.dart';

class LoginRepository {
  final LoginAuthService _authService;

  LoginRepository({LoginAuthService? authService})
    : _authService = authService ?? LoginAuthService();

  Future<String?> loadSavedEmail() async {
    final saved = await AuthPrefsService.getSavedUser();
    final email = saved['email']?.trim();
    return (email != null && email.isNotEmpty) ? email : null;
  }

  Future<void> saveSession(User user, {String? fallbackEmail}) async {
    await AuthPrefsService.saveUserSession(
      uid: user.uid,
      name: user.displayName ?? 'Pengguna',
      email: user.email ?? fallbackEmail ?? '',
      photoUrl: user.photoURL,
    );
  }

  Future<User> loginWithEmailPassword({
    required String email,
    required String password,
    Future<User?> Function(String identifier, String password)? customHandler,
  }) {
    return _authService.signInEmailPassword(
      email: email.trim(),
      password: password,
      customHandler: customHandler,
    );
  }

  Future<User> loginWithGoogle({Future<User?> Function()? customHandler}) {
    return _authService.signInGoogle(customHandler: customHandler);
  }

  Future<Object?> loginWithFacebook({
    Future<User?> Function()? customHandler,
  }) async {
    return _authService.signInGoogle(customHandler: customHandler);
  }
}
