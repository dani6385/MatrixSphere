import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/seller_user_login_appbar.dart';
import 'widgets/seller_user_login_body.dart';

class OwnerLoginScreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onAuthSuccess;

  const OwnerLoginScreen({
    super.key,
    this.usersPath = 'users',
    this.onAuthSuccess,
  });

  @override
  State<OwnerLoginScreen> createState() => _OwnerLoginScreenState();
}

class _OwnerLoginScreenState extends State<OwnerLoginScreen> {
  static const String _appKey = 'seller_sphere';
  static const String _appTitle = 'Seller Sphere';
  static const String _packageName = 'com.seller.sphere';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final SellerRoleGuard _roleGuard = SellerRoleGuard();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    AppTelemetryService.instance.setCurrentRoute('/auth/login');
    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.info,
        message: 'OwnerLoginScreen dibuka',
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false, Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              color ?? (isError ? Colors.red.shade700 : Colors.green.shade700),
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

  Future<void> _reportFailure({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
  }) async {
    final effectiveStack = stackTrace ?? StackTrace.current;

    await crashlyticsService.recordError(
      error,
      effectiveStack,
      reason: reason,
      fatal: fatal,
    );

    await AppTelemetryService.instance.recordCrash(
      app: MatrixAppSource.sellerSphere,
      error: error,
      stackTrace: effectiveStack,
      reason: reason,
      fatal: fatal,
      extra: extra,
    );

    try {
      await crashReportRtdbService.saveReport(
        appKey: _appKey,
        appTitle: _appTitle,
        packageName: _packageName,
        reason: reason,
        message: error.toString(),
        stackTrace: effectiveStack,
        fatal: fatal,
      );
    } catch (_) {}

    await rtdbService.logAppError(
      source: 'OwnerLoginScreen:$reason',
      error: error,
      stackTrace: effectiveStack,
    );
  }

  Future<void> _bindUserTelemetry(String uid) async {
    await crashlyticsService.setUserIdentifier(uid);
    await crashlyticsService.setCustomKey('app_name', _appKey);
    await crashlyticsService.setCustomKey('app_key', _appKey);
    await crashlyticsService.setCustomKey('app_label', _appTitle);
  }

  void _openShopRegistration({String? initialOwnerUid}) {
    if (!mounted) return;
    AppNavigation.pushToShopRegistration(context);
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    await crashlyticsService.log('OwnerLoginScreen: mencoba login ($email)');
    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message: 'Mencoba login ke Seller Sphere',
      extra: {'email': email},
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

    await _bindUserTelemetry(user.uid);

    final accessResult = await _roleGuard.evaluateSellerAccess(
      signOutOnReject: false,
    );

    final hasValidShopOrEmployee =
        (accessResult.shopId ?? '').trim().isNotEmpty ||
        (accessResult.employeeId ?? '').trim().isNotEmpty;

    if (!accessResult.isAllowed || !hasValidShopOrEmployee) {
      final rejectMsg =
          accessResult.rejectMessage ??
          'Lengkapi pendaftaran toko (foto & lokasi pertemuan) terlebih dahulu.';

      await AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.warning,
        message: 'Akses login ditolak oleh SellerRoleGuard: $rejectMsg',
        extra: {'uid': user.uid, 'email': email},
      );

      _showSnackBar(rejectMsg, color: Colors.orange.shade800);
      _openShopRegistration(initialOwnerUid: user.uid);
      return;
    }

    final resolvedRole = accessResult.role ?? 'SellerMember';

    await analyticsService.setUserContext(
      appKey: _appKey,
      appLabel: _appTitle,
      uid: user.uid,
      role: resolvedRole,
    );

    await analyticsService.logEvent(
      appKey: _appKey,
      appLabel: _appTitle,
      eventName: 'login_success',
      route: '/auth/login',
      params: <String, Object?>{
        'uid': user.uid,
        'role': resolvedRole,
        'method': 'email_password',
      },
    );

    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message: 'Login berhasil untuk uid ${user.uid}',
      extra: {
        'uid': user.uid,
        'role': resolvedRole,
        'shopId': accessResult.shopId,
        'employeeId': accessResult.employeeId,
      },
    );

    if (!mounted) return;
    _showSnackBar('Berhasil masuk ke Seller Sphere!');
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

  Future<void> _handleLoginSubmit() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    try {
      await _handleLogin();
    } on FirebaseAuthException catch (e, stack) {
      await _reportFailure(
        reason: 'seller_user_login_auth_exception_login',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': 'login', 'email': email, 'code': e.code},
      );
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'auth_login_failed',
        route: '/auth/login',
        params: <String, Object?>{'mode': 'login', 'error_code': e.code},
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await _reportFailure(
        reason: 'seller_user_login_error_login',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': 'login', 'email': email},
      );
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'auth_login_failed',
        route: '/auth/login',
        params: <String, Object?>{'mode': 'login', 'error_code': 'unknown'},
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
      appBar: const SellerUserLoginAppBar(),
      body: SellerUserLoginBody(
        formKey: _formKey,
        emailController: _emailController,
        passwordController: _passwordController,
        isLoading: _isLoading,
        obscurePassword: _obscurePassword,
        onTogglePasswordVisibility: () {
          setState(() => _obscurePassword = !_obscurePassword);
        },
        onSubmit: _handleLoginSubmit,
        onOpenShopRegistration: () => _openShopRegistration(
          initialOwnerUid: FirebaseAuth.instance.currentUser?.uid,
        ),
      ),
    );
  }
}
