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

class LoginResult {
  final String method;
  final String? identifier;
  final bool isRegistered;
  final String? name;
  final String? email;
  final String? phone;
  final Map<String, dynamic>? payload;

  const LoginResult({
    required this.method,
    this.identifier,
    this.isRegistered = true,
    this.name,
    this.email,
    this.phone,
    this.payload,
  });
}

class RegistrationPrefillData {
  final String? method;
  final String? identifier;
  final String? name;
  final String? email;
  final String? phone;
  final Map<String, dynamic>? extraData;

  const RegistrationPrefillData({
    this.method,
    this.identifier,
    this.name,
    this.email,
    this.phone,
    this.extraData,
  });
}

typedef PhoneLoginHandler = Future<LoginResult?> Function(String phoneNumber);
typedef CredentialsLoginHandler = Future<LoginResult?> Function(
  String usernameOrEmail,
  String password,
);
typedef SocialLoginHandler = Future<LoginResult?> Function();
typedef LoginSuccessCallback = void Function(LoginResult result);
typedef NavigateRegisterCallback = void Function(RegistrationPrefillData prefill);