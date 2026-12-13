import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
//import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:shared_services/shared_services.dart';

enum _AuthMode { login }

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

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final MatrixRoleGuard _roleGuard = MatrixRoleGuard();

  final _AuthMode _authMode = _AuthMode.login;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    AppTelemetryService.instance.setCurrentRoute('/auth/login');
    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'MatrixUserLoginScreen dibuka',
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
        return 'Email tidak terdaftar. Silakan periksa kembali atau daftar akun baru.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah digunakan oleh akun lain.';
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

  /// Mencatat error/exception ke CrashlyticsService, AppTelemetryService,
  /// CrashReportRtdbService, dan RtdbService.logAppError.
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
      app: MatrixAppSource.matrixSphere,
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
      source: 'MatrixUserLoginScreen:$reason',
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

  /// Menyimpan atau melengkapi data profil pengguna di RTDB (`users/{uid}` dan `matrix_sphere/{uid}`)
  Future<void> _syncUserProfileToRtdb(
    User user, {
    String? displayName,
    String? phoneNumber,
    bool isNewUser = false,
  }) async {
    final uid = user.uid;
    final nowIso = DateTime.now().toIso8601String();

    final existingUser = await rtdbService.getMap('${widget.usersPath}/$uid');
    final resolvedName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : (existingUser?['displayName']?.toString().trim().isNotEmpty == true
              ? existingUser!['displayName'].toString().trim()
              : (user.displayName ??
                    user.email?.split('@').first ??
                    'Pengguna'));

    final Map<String, Object?> existingRoles = existingUser?['roles'] is Map
        ? Map<String, Object?>.from(existingUser!['roles'] as Map)
        : <String, Object?>{};

    final userPayload = <String, Object?>{
      'uid': uid,
      'email': user.email ?? '',
      'displayName': resolvedName,
      if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
        'phoneNumber': phoneNumber.trim(),
      'isActive': existingUser?['isActive'] ?? true,
      'hasMatrixAccount': true,
      'isMatrixMember': true,
      'role': existingUser?['role'] ?? 'Pembeli',
      'roles': <String, Object?>{...existingRoles, 'isMatrixMember': true},
      'updatedAt': nowIso,
      if (isNewUser || existingUser == null) 'createdAt': nowIso,
    };

    await rtdbService.updateData('${widget.usersPath}/$uid', userPayload);

    final existingMatrixNode = await rtdbService.getMap('$_appKey/$uid');
    if (existingMatrixNode == null) {
      await rtdbService.updateData('$_appKey/$uid', <String, Object?>{
        'uid': uid,
        'displayName': resolvedName,
        'email': user.email ?? '',
        'joinedAt': nowIso,
        'status': 'active',
      });
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    await crashlyticsService.log(
      'MatrixUserLoginScreen: mencoba login ($email)',
    );
    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.matrixSphere,
      level: TelemetryLogLevel.info,
      message: 'Mencoba login ke Matrix Sphere',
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

    final accessResult = await _roleGuard.evaluateMatrixAccess(
      signOutOnReject: true,
    );

    if (!accessResult.isAllowed) {
      final rejectMsg =
          accessResult.rejectMessage ?? 'Akses ke Matrix Sphere ditolak.';

      await AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.warning,
        message: 'Akses login ditolak oleh MatrixRoleGuard: $rejectMsg',
        extra: {'uid': user.uid, 'email': email},
      );

      _showSnackBar(rejectMsg, isError: true);
      return;
    }

    final resolvedRole = accessResult.role ?? 'MatrixMember';

    if (!accessResult.hasMatrixAccount) {
      await _syncUserProfileToRtdb(user, isNewUser: false);
    }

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
      app: MatrixAppSource.matrixSphere,
      level: TelemetryLogLevel.info,
      message: 'Login berhasil untuk uid ${user.uid}',
      extra: {'uid': user.uid, 'role': resolvedRole},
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
      switch (_authMode) {
        case _AuthMode.login:
          await _handleLogin();
          break;
      }
    } on FirebaseAuthException catch (e, stack) {
      await _reportFailure(
        reason: 'matrix_user_login_auth_exception_${_authMode.name}',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': _authMode.name, 'email': email, 'code': e.code},
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await _reportFailure(
        reason: 'matrix_user_login_error_${_authMode.name}',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': _authMode.name, 'email': email},
      );
      // Di blok catch pada _submitForm() (untuk memantau kegagalan autentikasi):
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'auth_${_authMode.name}_failed',
        route: '/auth/login',
        params: <String, Object?>{
          'mode': _authMode.name,
          'error_code': e is FirebaseAuthException ? e.code : 'unknown',
        },
      );
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String get _headerTitle {
    switch (_authMode) {
      case _AuthMode.login:
        return 'Masuk ke Matrix Sphere';
    }
  }

  String get _headerSubtitle {
    switch (_authMode) {
      case _AuthMode.login:
        return 'Gunakan akun Matrix Sphere atau email terdaftar Anda untuk mulai berbelanja.';
    }
  }

  String get _submitButtonText {
    switch (_authMode) {
      case _AuthMode.login:
        return 'Masuk';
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
