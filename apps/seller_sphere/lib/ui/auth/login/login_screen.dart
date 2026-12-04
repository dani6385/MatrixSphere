import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
// Ganti import di bawah ini sesuai nama paket shared milikmu, contoh:
// import 'package:shared_services/shared_services.dart';

enum LoginAuthMethod { credentials, google, facebook, instagram, whatsapp }

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  /// Opsional: jika ingin menangani login email/password dari luar
  final Future<User?> Function(String identifier, String password)?
  onEmailPasswordLogin;

  /// Opsional: hubungkan ke handler OAuth / custom token untuk Facebook
  final Future<User?> Function()? onFacebookLogin;

  /// Opsional: hubungkan ke handler OAuth / custom token untuk Instagram
  final Future<User?> Function()? onInstagramLogin;

  /// Opsional: hubungkan ke handler verifikasi OTP / WhatsApp
  final Future<User?> Function()? onWhatsAppLogin;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.onEmailPasswordLogin,
    this.onFacebookLogin,
    this.onInstagramLogin,
    this.onWhatsAppLogin,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Jika GoogleAuthService sudah ada di paket shared, gunakan instance-nya:
  // final GoogleAuthService _googleAuthService = GoogleAuthService();

  bool _obscurePassword = true;
  LoginAuthMethod? _activeMethod;
  String? _savedEmailHint;

  bool get _isBusy => _activeMethod != null;

  @override
  void initState() {
    super.initState();
    _loadSavedHint();
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _runAuth(
    LoginAuthMethod method,
    Future<User> Function() action,
  ) async {
    if (_isBusy) return;
    setState(() => _activeMethod = method);

    try {
      await action();
      if (!mounted) return;
      widget.onLoginSuccess();
    } on AuthCancelledException {
      // Dibatalkan pengguna
    } on FirebaseAuthException catch (e) {
      _showError('Autentikasi gagal: ${e.message ?? e.code}');
    } catch (e) {
      _showError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _activeMethod = null);
      }
    }
  }

  Future<void> _loadSavedHint() async {
    final saved = await AuthPrefsService.getSavedUser();
    if (!mounted) return;
    setState(() {
      _savedEmailHint = saved['email'];
      if ((_identifierController.text.isEmpty) &&
          (saved['email'] != null && saved['email']!.isNotEmpty)) {
        _identifierController.text = saved['email']!;
      }
    });
  }

  Future<void> _completeLogin(User user) async {
    await AuthPrefsService.saveUserSession(
      uid: user.uid,
      name: user.displayName ?? 'Pengguna',
      email: user.email ?? _identifierController.text.trim(),
      photoUrl: user.photoURL,
    );

    if (!mounted) return;
    widget.onLoginSuccess();
  }

  Future<void> _handleEmailPasswordLogin() async {
    if (_isBusy) return;
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _activeMethod = LoginAuthMethod.credentials);

    try {
      final identifier = _identifierController.text.trim();
      final password = _passwordController.text;

      User? user;
      if (widget.onEmailPasswordLogin != null) {
        user = await widget.onEmailPasswordLogin!(identifier, password);
      } else {
        final credential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: identifier, password: password);
        user = credential.user;
      }

      if (user == null) {
        throw Exception('Data pengguna tidak ditemukan setelah login.');
      }

      await _completeLogin(user);
    } on FirebaseAuthException catch (e) {
      _showError('Login gagal: ${e.message ?? e.code}');
    } catch (e) {
      _showError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _activeMethod = null);
      }
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isBusy) return;
    setState(() => _activeMethod = LoginAuthMethod.google);

    try {
      // Sambungkan ke _googleAuthService.signInWithGoogle() dari paket shared:
      // final User user = await _googleAuthService.signInWithGoogle();
      // await _completeLogin(user);
      throw Exception(
        'Hubungkan _googleAuthService.signInWithGoogle() pada _handleGoogleLogin().',
      );
    } on FirebaseAuthException catch (e) {
      _showError('Autentikasi Google gagal: ${e.message ?? e.code}');
    } catch (e) {
      _showError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _activeMethod = null);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_person_rounded,
                        size: 40,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Masuk Akun',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gunakan email & kata sandi atau pilih metode masuk yang tersedia.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    if (_savedEmailHint != null &&
                        _savedEmailHint!.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.blue.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          'Sesi terakhir: $_savedEmailHint',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.blue.shade800,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Input Email / Username
                    TextFormField(
                      controller: _identifierController,
                      enabled: !_isBusy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        hintText: 'nama@email.com',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Email wajib diisi';
                        }
                        if (!text.contains('@')) {
                          return 'Format email belum valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Input Password
                    TextFormField(
                      controller: _passwordController,
                      enabled: !_isBusy,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleEmailPasswordLogin(),
                      decoration: InputDecoration(
                        labelText: 'Kata Sandi',
                        hintText: 'Masukkan kata sandi',
                        prefixIcon: const Icon(Icons.key_outlined),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Kata sandi wajib diisi';
                        }
                        if (value.length < 6) {
                          return 'Minimal 6 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Tombol Utama dengan AwakenButton
                    AwakenButton(
                      label: 'Masuk',
                      isLoading: _activeMethod == LoginAuthMethod.credentials,
                      onPressed: _isBusy
                          ? null
                          : () {
                              if (!(_formKey.currentState?.validate() ??
                                  false)) {
                                return;
                              }
                              _runAuth(
                                LoginAuthMethod.credentials,
                                () => _authService.signInWithEmailPassword(
                                  email: _identifierController.text,
                                  password: _passwordController.text,
                                ),
                              );
                            },
                      icon: const Icon(
                        Icons.login_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),
                    AwakenButton(
                      label: 'Masuk dengan Google',
                      isLoading: _activeMethod == LoginAuthMethod.google,
                      onPressed: _isBusy
                          ? null
                          : () => _runAuth(
                              LoginAuthMethod.google,
                              () => _authService.signInWithGoogle(),
                            ),
                      primaryColor: const Color(0xFF1565C0),
                      glowColor: const Color(0xFF42A5F5),
                      icon: const _ProviderBadge(
                        text: 'G',
                        backgroundColor: Colors.white,
                        textColor: Color(0xFF1565C0),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey.shade400)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'ATAU MASUK DENGAN',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey.shade400)),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Login via Google
                    AwakenButton(
                      label: 'Masuk dengan Google',
                      isLoading: _activeMethod == LoginAuthMethod.google,
                      onPressed: _isBusy ? null : _handleGoogleLogin,
                      primaryColor: const Color(0xFF1565C0),
                      glowColor: const Color(0xFF42A5F5),
                      icon: _ProviderBadge(
                        text: 'G',
                        backgroundColor: Colors.white,
                        textColor: const Color(0xFF1565C0),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Login via Facebook
                    AwakenButton(
                      label: 'Masuk dengan Facebook',
                      isLoading: _activeMethod == LoginAuthMethod.facebook,
                      onPressed: _isBusy
                          ? null
                          : () => _runAuth(
                              LoginAuthMethod.facebook,
                              () => _authService.signInWithFacebook(),
                            ),
                      primaryColor: const Color(0xFF1877F2),
                      glowColor: const Color(0xFF64B5F6),
                      icon: const _ProviderBadge(
                        text: 'f',
                        backgroundColor: Colors.white,
                        textColor: Color(0xFF1877F2),
                      ),
                    ),
                    /*const SizedBox(height: 12),
                    // Login via Instagram
                    AwakenButton(
                      label: 'Masuk dengan Instagram',
                      isLoading: _activeMethod == LoginAuthMethod.instagram,
                      onPressed: _isBusy
                          ? null
                          : () => _runAuth(LoginAuthMethod.instagram, () async {
                              final String customToken =
                                  await _requestInstagramCustomToken();
                              return _authService.signInWithInstagramToken(
                                customToken,
                              );
                            }),
                      primaryColor: const Color(0xFFC13584),
                      glowColor: const Color(0xFFF77737),
                      icon: const _ProviderBadge(
                        text: 'IG',
                        backgroundColor: Colors.white,
                        textColor: Color(0xFFC13584),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Login via WhatsApp
                    AwakenButton(
                      label: 'Masuk dengan WhatsApp',
                      isLoading: _activeMethod == LoginAuthMethod.whatsapp,
                      onPressed: _isBusy
                          ? null
                          : () => _runAuth(LoginAuthMethod.whatsapp, () async {
                              final String customToken =
                                  await _requestWhatsAppCustomToken();
                              return _authService.signInWithWhatsAppToken(
                                customToken,
                              );
                            }),
                      primaryColor: const Color(0xFF1B8A4B),
                      glowColor: const Color(0xFF25D366),
                      icon: const _ProviderBadge(
                        text: 'WA',
                        backgroundColor: Colors.white,
                        textColor: Color(0xFF1B8A4B),
                      ),
                    ),*/
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderBadge extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;

  const _ProviderBadge({
    required this.text,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w900,
          fontSize: text.length > 1 ? 10.5 : 15,
        ),
      ),
    );
  }
}
