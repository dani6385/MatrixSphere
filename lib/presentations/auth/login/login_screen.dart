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
    return Scaffold(
      appBar: LoginAppBar(
        title: 'Login MatrixSphere',
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: LoginBody(
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onSubmit: _handleLogin,
      ),
    );
  }
}
