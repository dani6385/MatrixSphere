// D:\matrixsphere\lib\presentations\auth\login\login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const LoginScreen({super.key, this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/login');
    unawaited(
      UnifiedService.instance.logScreenView(
        appKey: MatrixAppSource.matrixSphere.key,
        appLabel: MatrixAppSource.matrixSphere.label,
        screenName: 'login_screen',
        screenClass: 'LoginScreen',
      ),
    );
  }

  String _mapAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password tidak sesuai.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba lagi beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi jaringan bermasalah. Periksa internet Anda.';
      default:
        return e.message ?? 'Gagal masuk dengan Firebase Auth.';
    }
  }

  void _clearError() {
    if (_errorMessage != null && mounted) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _handleLogin(String identifier, String password) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final email = identifier.trim();

    if (Firebase.apps.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Firebase belum terinisialisasi.';
      });
      return;
    }

    if (!email.contains('@')) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gunakan alamat email yang terdaftar di Firebase Auth.';
      });
      return;
    }

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password)
          .timeout(const Duration(seconds: 15));

      final user = credential.user;
      if (user == null) {
        throw StateError('FirebaseAuth mengembalikan user null.');
      }

      final displayLabel = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (user.email ?? user.uid);

      unawaited(
        UnifiedService.instance
            .bindUser(user.uid, app: MatrixAppSource.matrixSphere)
            .then(
              (_) => UnifiedService.instance.setUserContext(
                appKey: MatrixAppSource.matrixSphere.key,
                appLabel: MatrixAppSource.matrixSphere.label,
                uid: user.uid,
              ),
            )
            .then(
              (_) => UnifiedService.instance.logEvent(
                appKey: MatrixAppSource.matrixSphere.key,
                appLabel: MatrixAppSource.matrixSphere.label,
                eventName: 'login_success',
                params: <String, Object?>{
                  'auth_mode': 'firebase_email_password',
                  'uid': user.uid,
                },
              ),
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.matrixSphere,
                level: TelemetryLogLevel.info,
                message: 'Login berhasil: $displayLabel (${user.uid})',
              ),
            ),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (widget.onLoginSuccess != null) {
        widget.onLoginSuccess!();
      } else {
        AppNavigation.goToHome(context);
      }
    } on FirebaseAuthException catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _mapAuthErrorMessage(e);
      });

      unawaited(
        UnifiedService.instance.recordLog(
          app: MatrixAppSource.matrixSphere,
          level: TelemetryLogLevel.warning,
          message: 'Login Firebase gagal (${e.code}) untuk: $email',
          error: e,
          stackTrace: stackTrace,
        ),
      );
    } on TimeoutException catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Waktu permintaan login habis. Coba lagi.';
      });

      unawaited(
        UnifiedService.instance.recordLog(
          app: MatrixAppSource.matrixSphere,
          level: TelemetryLogLevel.error,
          message: 'Timeout login Firebase untuk: $email',
          error: e,
          stackTrace: stackTrace,
        ),
      );
    } catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan saat memproses login.';
      });

      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.matrixSphere,
          error: e,
          stackTrace: stackTrace,
          reason: 'Error tak terduga saat login Firebase untuk: $email',
          fatal: false,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        title: 'MatrixSphere',
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _ModernLoginShell(
                isLoading: _isLoading,
                errorMessage: _errorMessage,
                onDismissError: _clearError,
                onSubmit: _handleLogin,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModernLoginShell extends StatelessWidget {
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onDismissError;
  final Future<void> Function(String identifier, String password) onSubmit;

  const _ModernLoginShell({
    required this.isLoading,
    required this.errorMessage,
    required this.onDismissError,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header identitas modern
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.primaryContainer,
                colorScheme.surfaceContainerHigh,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Internal Portal',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Masuk ke MatrixSphere',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Gunakan email terdaftar anggota MatrixSphere untuk melanjutkan.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Kartu form + banner error tepat di atas field email
        Card(
          elevation: 0,
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: errorMessage == null
                      ? const SizedBox.shrink()
                      : Padding(
                          key: ValueKey(errorMessage),
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _EmailTopErrorBanner(
                            message: errorMessage!,
                            onDismiss: onDismissError,
                          ),
                        ),
                ),
                LoginBody(
                  isLoading: isLoading,
                  errorMessage: errorMessage,
                  onSubmit: onSubmit,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmailTopErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _EmailTopErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.error.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: colorScheme.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onDismiss,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
