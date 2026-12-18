import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/navigations/shop_role_guard.dart';

import 'widgets/shop_user_login_appbar.dart';
import 'widgets/shop_user_login_body.dart';

class ShopUserLoginScreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onAuthSuccess;

  const ShopUserLoginScreen({
    super.key,
    this.usersPath = 'users',
    this.onAuthSuccess,
  });

  @override
  State<ShopUserLoginScreen> createState() => _ShopUserLoginScreenState();
}

class _ShopUserLoginScreenState extends State<ShopUserLoginScreen> {
  static const String _appKey = 'shop_sphere';
  static const String _appTitle = 'Shop Sphere';
  static const String _packageName = 'com.shop.sphere';

  final UnifiedService _unifiedService = UnifiedService.instance;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final ShopRoleGuard _roleGuard = ShopRoleGuard();

  ShopAuthMode _authMode = ShopAuthMode.login;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute('/auth/login');
    unawaited(
      _unifiedService.logScreenView(
        appKey: _appKey,
        appLabel: _appTitle,
        screenName: 'shop_user_login_screen',
        screenClass: 'ShopUserLoginScreen',
      ),
    );
    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'ShopUserLoginScreen dibuka',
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

  void _switchMode(ShopAuthMode newMode) {
    setState(() {
      _authMode = newMode;
      _formKey.currentState?.reset();
    });
    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Berpindah mode autentikasi ke ${newMode.name}',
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

  void _reportFailure({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
  }) {
    final effectiveStack = stackTrace ?? StackTrace.current;

    unawaited(
      _unifiedService.recordCrash(
        app: MatrixAppSource.shopSphere,
        error: error,
        stackTrace: effectiveStack,
        reason: reason,
        fatal: fatal,
        extra: <String, dynamic>{
          'appTitle': _appTitle,
          'packageName': _packageName,
          'source': 'ShopUserLoginScreen:$reason',
          ...extra,
        },
      ),
    );
  }

  void _bindUserTelemetry(String uid, {String? role}) {
    unawaited(
      _unifiedService
          .bindUser(uid, app: MatrixAppSource.shopSphere)
          .then(
            (_) => _unifiedService.setUserContext(
              appKey: _appKey,
              appLabel: _appTitle,
              uid: uid,
              role: role,
            ),
          ),
    );
  }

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
      'hasShopAccount': true,
      'isShopMember': true,
      'role': existingUser?['role'] ?? 'Pembeli',
      'roles': <String, Object?>{...existingRoles, 'isShopMember': true},
      'updatedAt': nowIso,
      if (isNewUser || existingUser == null) 'createdAt': nowIso,
    };

    await rtdbService.updateData('${widget.usersPath}/$uid', userPayload);

    final existingShopNode = await rtdbService.getMap('$_appKey/$uid');
    if (existingShopNode == null) {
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

    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Mencoba login ke Shop Sphere',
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

    final accessResult = await _roleGuard.evaluateShopAccess(
      signOutOnReject: true,
    );

    if (!accessResult.isAllowed) {
      final rejectMsg =
          accessResult.rejectMessage ?? 'Akses ke Shop Sphere ditolak.';
      unawaited(
        _unifiedService.recordLog(
          app: MatrixAppSource.shopSphere,
          level: TelemetryLogLevel.warning,
          message: 'Akses login ditolak oleh ShopRoleGuard: $rejectMsg',
          extra: {'uid': user.uid, 'email': email},
        ),
      );
      _showSnackBar(rejectMsg, isError: true);
      return;
    }

    if (!accessResult.hasShopAccount) {
      await _syncUserProfileToRtdb(user, isNewUser: false);
    }

    final resolvedRole = accessResult.role ?? 'Pembeli';
    _bindUserTelemetry(user.uid, role: resolvedRole);

    unawaited(
      _unifiedService.logEvent(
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
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Login berhasil untuk uid ${user.uid}',
        extra: {'uid': user.uid, 'role': resolvedRole},
      ),
    );

    if (!mounted) return;
    _showSnackBar('Berhasil masuk ke Shop Sphere!');
    _navigateAfterSuccess();
  }

  Future<void> _handleRegister() async {
    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Mencoba registrasi akun baru di Shop Sphere',
        extra: {'email': email},
      ),
    );

    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal membuat akun pengguna.',
      );
    }

    await user.updateDisplayName(fullName);
    await _syncUserProfileToRtdb(
      user,
      displayName: fullName,
      phoneNumber: phone,
      isNewUser: true,
    );

    _bindUserTelemetry(user.uid, role: 'Pembeli');

    unawaited(
      _unifiedService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'register_success',
        route: '/auth/login',
        params: <String, Object?>{
          'uid': user.uid,
          'role': 'Pembeli',
          'method': 'email_password',
        },
      ),
    );

    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Registrasi berhasil untuk uid ${user.uid}',
        extra: {'uid': user.uid, 'email': email},
      ),
    );

    if (!mounted) return;
    _showSnackBar('Registrasi berhasil! Selamat datang di Shop Sphere.');
    _navigateAfterSuccess();
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();

    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Mengirim email reset kata sandi',
        extra: {'email': email},
      ),
    );

    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

    unawaited(
      _unifiedService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'forgot_password_sent',
        route: '/auth/login',
        params: <String, Object?>{'email': email},
      ),
    );

    unawaited(
      _unifiedService.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Tautan reset kata sandi berhasil dikirim ke $email',
      ),
    );

    if (!mounted) return;
    _showSnackBar(
      'Tautan reset kata sandi telah dikirim ke $email. Periksa kotak masuk atau folder spam.',
    );
    _switchMode(ShopAuthMode.login);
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
        case ShopAuthMode.login:
          await _handleLogin();
          break;
        case ShopAuthMode.register:
          await _handleRegister();
          break;
        case ShopAuthMode.forgotPassword:
          await _handleForgotPassword();
          break;
      }
    } on FirebaseAuthException catch (e, stack) {
      _reportFailure(
        reason: 'shop_user_login_auth_exception_${_authMode.name}',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': _authMode.name, 'email': email, 'code': e.code},
      );
      unawaited(
        _unifiedService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_${_authMode.name}_failed',
          route: '/auth/login',
          params: <String, Object?>{
            'mode': _authMode.name,
            'error_code': e.code,
          },
        ),
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      _reportFailure(
        reason: 'shop_user_login_error_${_authMode.name}',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'mode': _authMode.name, 'email': email},
      );
      unawaited(
        _unifiedService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_${_authMode.name}_failed',
          route: '/auth/login',
          params: <String, Object?>{
            'mode': _authMode.name,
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

  String get _headerTitle {
    switch (_authMode) {
      case ShopAuthMode.login:
        return 'Masuk ke Shop Sphere';
      case ShopAuthMode.register:
        return 'Buat Akun Baru';
      case ShopAuthMode.forgotPassword:
        return 'Lupa Kata Sandi';
    }
  }

  String get _headerSubtitle {
    switch (_authMode) {
      case ShopAuthMode.login:
        return 'Gunakan akun Matrix Sphere atau email terdaftar Anda untuk mulai berbelanja.';
      case ShopAuthMode.register:
        return 'Daftarkan akun Anda untuk mengakses seluruh ekosistem Matrix Sphere.';
      case ShopAuthMode.forgotPassword:
        return 'Masukkan email terdaftar Anda untuk menerima tautan pengaturan ulang kata sandi.';
    }
  }

  String get _submitButtonText {
    switch (_authMode) {
      case ShopAuthMode.login:
        return 'Masuk';
      case ShopAuthMode.register:
        return 'Daftar Sekarang';
      case ShopAuthMode.forgotPassword:
        return 'Kirim Tautan Reset';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShopUserLoginAppBar(title: _headerTitle),
      body: ShopUserLoginBody(
        formKey: _formKey,
        authMode: _authMode,
        headerTitle: _headerTitle,
        headerSubtitle: _headerSubtitle,
        submitButtonText: _submitButtonText,
        nameController: _nameController,
        emailController: _emailController,
        phoneController: _phoneController,
        passwordController: _passwordController,
        confirmPasswordController: _confirmPasswordController,
        isLoading: _isLoading,
        obscurePassword: _obscurePassword,
        obscureConfirmPassword: _obscureConfirmPassword,
        onTogglePasswordVisibility: () {
          setState(() => _obscurePassword = !_obscurePassword);
        },
        onToggleConfirmPasswordVisibility: () {
          setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
        },
        onSwitchMode: _switchMode,
        onSubmit: _submitForm,
      ),
    );
  }
}
