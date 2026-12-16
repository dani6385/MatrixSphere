import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:seller_sphere/presentations/auth/registrations/shop_registration_screen.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/owner_login_appbar.dart';
import 'widgets/owner_login_body.dart';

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
  static const String _routeName = '/auth/login';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final SellerRoleGuard _roleGuard = SellerRoleGuard();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String _currentLoginStep = 'idle';

  @override
  void initState() {
    super.initState();
    _initScreenTelemetry();
  }

  Future<void> _initScreenTelemetry() async {
    AppTelemetryService.instance.setCurrentRoute(_routeName);
    await crashlyticsService.bindDeviceMetadata();

    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.info,
        message: 'OwnerLoginScreen dibuka',
        extra: const {'packageName': _packageName},
      ),
    );

    unawaited(
      analyticsService.logScreenView(
        appKey: _appKey,
        appLabel: _appTitle,
        screenName: 'owner_login_screen',
        screenClass: 'OwnerLoginScreen',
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

  /// Pelaporan crash terpusat menggunakan:
  /// - DeviceInfoHelper (metadata perangkat)
  /// - CrashlyticsService (breadcrumb & non-fatal/fatal error)
  /// - AppTelemetryService (RTDB `telemetry/crashes/seller_sphere` — satu pintu agar tidak ganda dengan CrashReportRtdbService)
  /// - RtdbService.logAppError (log error kompatibilitas)
  Future<void> _reportFailure({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
  }) async {
    final effectiveStack = stackTrace ?? StackTrace.current;
    final deviceInfo = await DeviceInfoHelper.getDeviceInfo();

    await crashlyticsService.setCustomKey('last_login_step', _currentLoginStep);
    await crashlyticsService.setCustomKey('package_name', _packageName);

    await AppTelemetryService.instance.recordCrash(
      app: MatrixAppSource.sellerSphere,
      error: error,
      stackTrace: effectiveStack,
      reason: reason,
      fatal: fatal,
      extra: <String, dynamic>{
        'appTitle': _appTitle,
        'packageName': _packageName,
        'step': _currentLoginStep,
        'device': deviceInfo,
        ...extra,
      },
    );

    try {
      await rtdbService.logAppError(
        source: 'OwnerLoginScreen:$reason',
        error: error,
        stackTrace: effectiveStack,
      );
    } catch (_) {}
  }

  Future<void> _bindUserTelemetry(String uid) async {
    await AppTelemetryService.instance.bindUser(
      uid,
      app: MatrixAppSource.sellerSphere,
    );
    await crashlyticsService.bindDeviceMetadata();
    await crashlyticsService.setCustomKey('package_name', _packageName);
  }

  void _openShopRegistration({String? initialOwnerUid}) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ShopRegistrationScreen(ownerUid: FirebaseAuth.instance.currentUser!.uid),
        ),
      );
    });
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    _currentLoginStep = 'sign_in_with_email';
    await crashlyticsService.log('OwnerLoginScreen: mencoba login ($email)');
    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message: 'Mencoba login ke Seller Sphere',
      extra: {'email': email, 'packageName': _packageName},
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

    _currentLoginStep = 'bind_user_telemetry';
    await _bindUserTelemetry(user.uid);

    _currentLoginStep = 'evaluate_seller_access';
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
        extra: {
          'uid': user.uid,
          'email': email,
          'packageName': _packageName,
          'shopId': accessResult.shopId,
          'employeeId': accessResult.employeeId,
        },
      );

      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'auth_login_rejected_guard',
        route: _routeName,
        params: <String, Object?>{'uid': user.uid, 'reason': rejectMsg},
      );

      _showSnackBar(rejectMsg, color: Colors.orange.shade800);
      _openShopRegistration(initialOwnerUid: user.uid);
      return;
    }

    final resolvedRole = accessResult.role ?? 'SellerMember';

    _currentLoginStep = 'analytics_set_context';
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
      route: _routeName,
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
        'packageName': _packageName,
      },
    );

    _currentLoginStep = 'completed';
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
        route: _routeName,
        params: <String, Object?>{
          'mode': 'login',
          'error_code': e.code,
          'step': _currentLoginStep,
        },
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
        route: _routeName,
        params: <String, Object?>{
          'mode': 'login',
          'error_code': 'unknown',
          'step': _currentLoginStep,
        },
      );
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      _currentLoginStep = 'idle';
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const OwnerLoginAppBar(),
      body: OwnerLoginBody(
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
