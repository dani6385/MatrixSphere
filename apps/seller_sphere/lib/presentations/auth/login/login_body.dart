import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

enum LoginAuthMethod { credentials, google, facebook, instagram, whatsapp }

/// WADAH UTAMA HALAMAN LOGIN
/// Mengelola state autentikasi, sesi, dan layout luar halaman login.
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
        user = await _authService.signInWithEmailPassword(
          email: identifier,
          password: password,
        );
      }

      if (user == null) {
        throw Exception('Data pengguna tidak ditemukan setelah login.');
      }

      await _completeLogin(user);
    } on AuthCancelledException {
      // Dibatalkan pengguna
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
      // Sambungkan ke handler Google Auth dari paket shared:
      // final User user = await _googleAuthService.signInWithGoogle();
      // await _completeLogin(user);
      throw Exception(
        'Hubungkan handler signInWithGoogle() pada _handleGoogleLogin().',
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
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

                  // WADAH BODY: Input Email, Kata Sandi, Tombol Masuk & Google
                  LoginBody(
                    formKey: _formKey,
                    identifierController: _identifierController,
                    passwordController: _passwordController,
                    obscurePassword: _obscurePassword,
                    activeMethod: _activeMethod,
                    isBusy: _isBusy,
                    onToggleObscurePassword: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    onSubmitCredentials: _handleEmailPasswordLogin,
                    onGoogleLogin: _handleGoogleLogin,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// WADAH BODY LOGIN
/// Menampung form input teks (email & kata sandi), tombol masuk, dan tombol Google.
class LoginBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController identifierController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final LoginAuthMethod? activeMethod;
  final bool isBusy;
  final VoidCallback onToggleObscurePassword;
  final VoidCallback onSubmitCredentials;
  final VoidCallback onGoogleLogin;

  const LoginBody({
    super.key,
    required this.formKey,
    required this.identifierController,
    required this.passwordController,
    required this.obscurePassword,
    required this.activeMethod,
    required this.isBusy,
    required this.onToggleObscurePassword,
    required this.onSubmitCredentials,
    required this.onGoogleLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Input Email
          TextFormField(
            controller: identifierController,
            enabled: !isBusy,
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

          // Input Kata Sandi
          TextFormField(
            controller: passwordController,
            enabled: !isBusy,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmitCredentials(),
            decoration: InputDecoration(
              labelText: 'Kata Sandi',
              hintText: 'Masukkan kata sandi',
              prefixIcon: const Icon(Icons.key_outlined),
              suffixIcon: IconButton(
                onPressed: onToggleObscurePassword,
                icon: Icon(
                  obscurePassword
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

          // Tombol Masuk Email & Kata Sandi
          AwakenButton(
            label: 'Masuk',
            isLoading: activeMethod == LoginAuthMethod.credentials,
            onPressed: isBusy ? null : onSubmitCredentials,
            icon: const Icon(
              Icons.login_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),

          // Pemisah Metode Login Lain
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
            isLoading: activeMethod == LoginAuthMethod.google,
            onPressed: isBusy ? null : onGoogleLogin,
            primaryColor: const Color(0xFF1565C0),
            glowColor: const Color(0xFF42A5F5),
            icon: const _ProviderBadge(
              text: 'G',
              backgroundColor: Colors.white,
              textColor: Color(0xFF1565C0),
            ),
          ),
        ],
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