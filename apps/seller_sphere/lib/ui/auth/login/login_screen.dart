import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginScreen({super.key, required this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  String? _savedEmailHint;

  @override
  void initState() {
    super.initState();
    _loadLastSavedUser();
  }

  Future<void> _loadLastSavedUser() async {
    final saved = await AuthPrefsService.getSavedUser();
    if (!mounted) return;
    setState(() {
      _savedEmailHint = saved['email'];
    });
  }

  final GoogleAuthService _googleAuthService = GoogleAuthService(
    // Opsional: isi overrideWebClientId jika app ini memakai Web Client ID berbeda
    // overrideWebClientId: 'WEB_CLIENT_ID_SELLER_SPHERE.apps.googleusercontent.com',
  );
  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);

    try {
      final User user = await _googleAuthService.signInWithGoogle();
      debugPrint('Firebase user: ${user.uid}, email: ${user.email}');
      await AuthPrefsService.saveUserSession(
        uid: user.uid,
        name: user.displayName ?? 'Pengguna',
        email: user.email ?? '',
        photoUrl: user.photoURL,
      );
      debugPrint('Session saved, calling onLoginSuccess');
      if (!mounted) return;
      widget.onLoginSuccess();
      AppNavigation.goToHome(context);
    } on GoogleSignInCancelledException {
      // Pengguna membatalkan dialog login Google, tidak perlu tampilkan error
    } on FirebaseAuthException catch (e) {
      _showError('Autentikasi gagal: ${e.message ?? e.code}');
    } catch (e) {
      _showError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.hub_rounded,
                      size: 44,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Selamat Datang',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Masuk menggunakan akun Google untuk melanjutkan ke dashboard aplikasi.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (_savedEmailHint != null &&
                      _savedEmailHint!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'Sesi terakhir: $_savedEmailHint',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  AwakenButton(
                    label: 'Masuk dengan Google',
                    isLoading: _isLoading,
                    onPressed: _handleGoogleSignIn,
                    icon: Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'G',
                        style: TextStyle(
                          color: Color(0xFF1565C0),
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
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

extension on GoogleSignInAuthentication {}

extension on GoogleSignIn {}
