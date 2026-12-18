import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/matrix_user_login_appbar.dart';
import 'widgets/matrix_user_login_body.dart';

class MatrixUserLoginScreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onAuthSuccess;

  const MatrixUserLoginScreen({
    super.key,
    this.usersPath = 'users',
    this.onAuthSuccess,
  });

  @override
  State<MatrixUserLoginScreen> createState() => _MatrixUserLoginScreenState();
}

class _MatrixUserLoginScreenState extends State<MatrixUserLoginScreen> {
  static const String _appKey = 'matrix_sphere';
  static const String _appTitle = 'Matrix Sphere';
  static const String _packageName = 'com.matrix.sphere';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final MatrixRoleGuard _roleGuard = MatrixRoleGuard();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/auth/login');
    unawaited(
      UnifiedService.instance.logScreenView(
        appKey: _appKey,
        appLabel: _appTitle,
        screenName: 'matrix_user_login_screen',
        screenClass: 'MatrixUserLoginScreen',
      ),
    );
    unawaited(
      UnifiedService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'MatrixUserLoginScreen dibuka',
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Email tidak terdaftar. Silakan hubungi administrator.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan oleh administrator.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).';
    }
  }

  void _reportFailure({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
  }) {
    final effectiveStack = stackTrace ?? StackTrace.current;

    unawaited(
      UnifiedService.instance.recordCrash(
        app: MatrixAppSource.matrixSphere,
        error: error,
        stackTrace: effectiveStack,
        reason: reason,
        fatal: fatal,
        extra: <String, dynamic>{
          'appTitle': _appTitle,
          'packageName': _packageName,
          'source': 'MatrixUserLoginScreen:$reason',
          ...extra,
        },
      ),
    );
  }

  void _bindUserTelemetry(String uid, {String? role}) {
    unawaited(
      UnifiedService.instance
          .bindUser(uid, app: MatrixAppSource.matrixSphere)
          .then(
            (_) => UnifiedService.instance.setUserContext(
              appKey: _appKey,
              appLabel: _appTitle,
              uid: uid,
              role: role,
            ),
          ),
    );
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    unawaited(
      UnifiedService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'Mencoba login ke Matrix Sphere',
        extra: {'email': email},
      ),
    );

    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal mendapatkan sesi pengguna.',
      );
    }

    final accessResult = await _roleGuard.evaluateMatrixAccess(
      signOutOnReject: true,
    );

    if (!accessResult.isAllowed) {
      final rejectMsg =
          accessResult.rejectMessage ?? 'Akses ke Matrix Sphere ditolak.';

      unawaited(
        UnifiedService.instance.recordLog(
          app: MatrixAppSource.matrixSphere,
          level: TelemetryLogLevel.warning,
          message: 'Akses login ditolak oleh MatrixRoleGuard: $rejectMsg',
          extra: {'uid': user.uid, 'email': email},
        ),
      );

      _showSnackBar(rejectMsg, isError: true);
      return;
    }

    final resolvedRole = accessResult.role ?? 'MatrixMember';

    _bindUserTelemetry(user.uid, role: resolvedRole);

    unawaited(
      UnifiedService.instance.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'login_success',
        route: '/auth/login',
        params: <String, Object?>{
          'uid': user.uid,
          'role': resolvedRole,
          'method': 'email_password',
        },
      ),
    );

    unawaited(
      UnifiedService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'Login berhasil untuk uid ${user.uid}',
        extra: {'uid': user.uid, 'role': resolvedRole},
      ),
    );

    if (!mounted) return;
    _showSnackBar('Berhasil masuk ke Matrix Sphere!');
    _navigateAfterSuccess();
  }

  void _navigateAfterSuccess() {
    if (widget.onAuthSuccess != null) {
      widget.onAuthSuccess!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      AppNavigation.goToHome(context);
    }
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    try {
      await _handleLogin();
    } on FirebaseAuthException catch (e, stack) {
      _reportFailure(
        reason: 'matrix_user_login_auth_exception_login',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': 'login', 'email': email, 'code': e.code},
      );
      unawaited(
        UnifiedService.instance.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_login_failed',
          route: '/auth/login',
          params: <String, Object?>{
            'mode': 'login',
            'error_code': e.code,
          },
        ),
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      _reportFailure(
        reason: 'matrix_user_login_error_login',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': 'login', 'email': email},
      );
      unawaited(
        UnifiedService.instance.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_login_failed',
          route: '/auth/login',
          params: <String, Object?>{
            'mode': 'login',
            'error_code': 'unknown',
          },
        ),
      );
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MatrixUserLoginAppBar(),
      body: MatrixUserLoginBody(
        formKey: _formKey,
        emailController: _emailController,
        passwordController: _passwordController,
        isLoading: _isLoading,
        obscurePassword: _obscurePassword,
        onTogglePasswordVisibility: () {
          setState(() => _obscurePassword = !_obscurePassword);
        },
        onSubmit: _submitForm,
      ),
    );
  }
}
