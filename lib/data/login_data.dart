import 'package:shared_services/shared_services.dart';
import '../models/login_models.dart';

class LoginData {
  final AuthService _authService;

  LoginData({AuthService? authService}) : _authService = authService ?? AuthService();

  Future<LoginResult?> signInWithCredentials(
    String userOrEmail,
    String password,
  ) async {
    final user = await _authService.signInWithUsernameOrEmailPassword(
      usernameOrEmail: userOrEmail,
      password: password,
    );

    return LoginResult(
      method: 'credentials',
      identifier: user.email ?? userOrEmail.trim(),
      name: user.displayName,
      email: user.email,
      phone: user.phoneNumber,
      isRegistered: true,
    );
  }
}