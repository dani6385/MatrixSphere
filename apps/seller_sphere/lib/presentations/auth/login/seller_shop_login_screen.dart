// matrixsphere/apps/seller_sphere/lib/presentations/auth/login/seller_login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

enum _SellerAuthMode { login }

class SellerLoginScreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onAuthSuccess;
  final VoidCallback? onOpenShopRegistration;

  const SellerLoginScreen({
    super.key,
    this.usersPath = 'users',
    this.onAuthSuccess,
    this.onOpenShopRegistration,
  });

  @override
  State<SellerLoginScreen> createState() => _SellerLoginScreenState();
}

class _SellerLoginScreenState extends State<SellerLoginScreen> {
  static const String _appKey = 'seller_sphere';
  static const String _appTitle = 'Seller Sphere';
  static const String _packageName = 'com.seller.sphere';
  static const String _routeName = '/auth/login';

  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final SellerRoleGuard _roleGuard = SellerRoleGuard();

  _SellerAuthMode _authMode = _SellerAuthMode.login;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    AppTelemetryService.instance.setCurrentRoute(_routeName);
    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.info,
        message: 'SellerLoginScreen dibuka',
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(_SellerAuthMode newMode) {
    setState(() {
      _authMode = newMode;
      _formKey.currentState?.reset();
    });
    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.info,
        message: 'Berpindah mode autentikasi seller ke ${newMode.name}',
      ),
    );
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
        return 'Email tidak terdaftar. Silakan periksa kembali atau ajukan toko baru.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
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
      source: 'SellerLoginScreen:$reason',
      error: error,
      stackTrace: effectiveStack,
    );
  }

  Future<void> _bindUserTelemetry(String uid, {String? shopId}) async {
    await crashlyticsService.setUserIdentifier(uid);
    await crashlyticsService.setCustomKey('app_name', _appKey);
    await crashlyticsService.setCustomKey('app_key', _appKey);
    await crashlyticsService.setCustomKey('app_label', _appTitle);
    if (shopId != null && shopId.trim().isNotEmpty) {
      await crashlyticsService.setCustomKey('shop_id', shopId.trim());
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    await crashlyticsService.log('SellerLoginScreen: mencoba login ($email)');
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

    // Tolak login jika bukan pekerja seller aktif, belum di-approve Matrix,
    // atau belum memiliki ID penjual (shopId) resmi.
    final accessResult = await _roleGuard.evaluateSellerAccess(
      signOutOnReject: true,
      messageOnReject:
          'Login ditolak: Akun ini bukan pekerja Seller atau belum memiliki ID penjual (shopId) yang disetujui.',
    );

    final hasValidShopId =
        accessResult.shopId != null && accessResult.shopId!.trim().isNotEmpty;

    if (!accessResult.isAllowed || !hasValidShopId) {
      final rejectMsg =
          accessResult.rejectMessage ??
          'Login ditolak: Akun bukan pekerja Seller atau belum memiliki ID penjual.';

      await AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.warning,
        message: 'Akses login Seller ditolak: $rejectMsg',
        extra: {
          'uid': user.uid,
          'email': email,
          'isSellerWorker': accessResult.isSellerWorker,
          'isMatrixVerified': accessResult.isMatrixVerified,
          'shopId': accessResult.shopId,
        },
      );

      _showSnackBar(rejectMsg, isError: true);
      return;
    }

    final resolvedShopId = accessResult.shopId!.trim();
    await _bindUserTelemetry(user.uid, shopId: resolvedShopId);

    try {
      await analyticsService.setUserContext(
        appKey: _appKey,
        appLabel: _appTitle,
        uid: user.uid,
        role: accessResult.role ?? 'Pekerja Seller',
      );
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'seller_login_success',
        route: _routeName,
        params: <String, Object?>{
          'uid': user.uid,
          'shop_id': resolvedShopId,
          'role': accessResult.role ?? 'Pekerja Seller',
          'method': 'email_password',
        },
      );
    } catch (_) {}

    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message:
          'Login Seller berhasil untuk uid ${user.uid} (shopId: $resolvedShopId)',
      extra: {
        'uid': user.uid,
        'shopId': resolvedShopId,
        'role': accessResult.role ?? 'Pekerja Seller',
      },
    );

    if (!mounted) return;
    _showSnackBar(
      'Berhasil masuk sebagai ${accessResult.role ?? 'Pekerja Seller'} ($resolvedShopId).',
    );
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

  void _openShopRegistration() {
    if (widget.onOpenShopRegistration != null) {
      widget.onOpenShopRegistration!();
      return;
    }
    Navigator.of(context).pushNamed('/auth/shopId/register');
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    try {
      switch (_authMode) {
        case _SellerAuthMode.login:
          await _handleLogin();
          break;
      }
    } on FirebaseAuthException catch (e, stack) {
      await _reportFailure(
        reason: 'seller_login_auth_exception_${_authMode.name}',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': _authMode.name, 'email': email, 'code': e.code},
      );
      try {
        await analyticsService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_${_authMode.name}_failed',
          route: _routeName,
          params: <String, Object?>{
            'mode': _authMode.name,
            'error_code': e.code,
          },
        );
      } catch (_) {}
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await _reportFailure(
        reason: 'seller_login_error_${_authMode.name}',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': _authMode.name, 'email': email},
      );
      try {
        await analyticsService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_${_authMode.name}_failed',
          route: _routeName,
          params: <String, Object?>{
            'mode': _authMode.name,
            'error_code': 'unknown',
          },
        );
      } catch (_) {}
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String get _headerTitle {
    switch (_authMode) {
      case _SellerAuthMode.login:
        return 'Masuk ke Seller Sphere';
    }
  }

  String get _headerSubtitle {
    switch (_authMode) {
      case _SellerAuthMode.login:
        return 'Khusus akun pekerja/pemilik Seller yang telah disetujui MatrixSphere dan memiliki ID penjual (shopId).';
    }
  }

  String get _submitButtonText {
    switch (_authMode) {
      case _SellerAuthMode.login:
        return 'Masuk Seller';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_headerTitle),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _headerTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _headerSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_authMode == _SellerAuthMode.login) ...[
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitForm(),
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Kata sandi wajib diisi';
                          }
                          if (value.length < 6) {
                            return 'Kata sandi minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 24),

                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                _submitButtonText,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (_authMode == _SellerAuthMode.login)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Belum punya toko terdaftar?'),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : _openShopRegistration,
                            child: const Text(
                              'Daftar Toko',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Sudah ingat kata sandi?'),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () => _switchMode(_SellerAuthMode.login),
                            child: const Text(
                              'Kembali ke Login',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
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
