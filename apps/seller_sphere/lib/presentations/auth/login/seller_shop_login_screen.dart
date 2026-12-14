// matrixsphere/apps/seller_sphere/lib/presentations/auth/login/seller_login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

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

  static const String _defaultNotSellerMessage =
      'Akun Anda tidak terdaftar sebagai anggota seller ataupun pekerja seller. '
      'Jika kamu pekerja seller, hubungi admin untuk menambahkan akun anda dan anda bisa masuk.';

  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final SellerRoleGuard _roleGuard = SellerRoleGuard();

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

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (e) {
      final errText = e.toString().toLowerCase();
      if (errText.contains('permission_denied') ||
          errText.contains('permission denied')) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> _showNotSellerDialog(String message) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange.shade700,
            size: 36,
          ),
          title: const Text('Akses Seller Ditolak'),
          content: Text(
            message.trim().isNotEmpty
                ? message.trim()
                : _defaultNotSellerMessage,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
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

  bool _checkPendingSellerApplication({
    required Map<String, dynamic>? approvalNode,
    required Map<String, dynamic>? userProfile,
    required Map<String, dynamic>? shopSphereNode,
  }) {
    final statusCandidates = [
      approvalNode?['approvalStatus'],
      approvalNode?['verificationStatus'],
      approvalNode?['status'],
      userProfile?['approvalStatus'],
      userProfile?['shopApprovalStatus'],
      shopSphereNode?['approvalStatus'],
      shopSphereNode?['status'],
    ];

    final hasPendingStatus = statusCandidates.any((raw) {
      final value = (raw ?? '').toString().trim().toLowerCase();
      return value == 'pending' ||
          value == 'pending_approval' ||
          value == 'waiting_approval' ||
          value == 'menunggu approval' ||
          value == 'menunggu approval matrixsphere';
    });

    final hasApplicationFlag =
        approvalNode != null ||
        userProfile?['hasSellerAccount'] == true ||
        userProfile?['hasShopAccount'] == true ||
        userProfile?['isApplyingSeller'] == true ||
        shopSphereNode?['isApplyingSeller'] == true;

    return hasPendingStatus || hasApplicationFlag;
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

    final uid = user.uid;

    // 1. Evaluasi akses penjual / pekerja seller aktif
    final accessResult = await _roleGuard.evaluateSellerAccess(
      signOutOnReject: false,
    );

    final hasValidShopId =
        accessResult.shopId != null && accessResult.shopId!.trim().isNotEmpty;

    if (accessResult.isAllowed && hasValidShopId) {
      final resolvedShopId = accessResult.shopId!.trim();
      await _bindUserTelemetry(uid, shopId: resolvedShopId);

      try {
        await analyticsService.setUserContext(
          appKey: _appKey,
          appLabel: _appTitle,
          uid: uid,
          role: accessResult.role ?? 'Pekerja Seller',
        );
        await analyticsService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'seller_login_success',
          route: _routeName,
          params: <String, Object?>{
            'uid': uid,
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
            'Login Seller berhasil untuk uid $uid (shopId: $resolvedShopId)',
        extra: {
          'uid': uid,
          'shopId': resolvedShopId,
          'role': accessResult.role ?? 'Pekerja Seller',
        },
      );

      if (!mounted) return;
      _showSnackBar(
        'Berhasil masuk sebagai ${accessResult.role ?? 'Pekerja Seller'} ($resolvedShopId).',
      );
      _navigateAfterSuccess();
      return;
    }

    // 2. Pengecualian: Jika user sedang mengajukan menjadi penjual -> sukseskan login
    final approvalNode = await _safeGetMap('matrix_shop_approvals/$uid');
    final userProfile = await _safeGetMap('${widget.usersPath}/$uid');
    final shopSphereNode = await _safeGetMap('shop_sphere/$uid');

    final isPendingApplication = _checkPendingSellerApplication(
      approvalNode: approvalNode,
      userProfile: userProfile,
      shopSphereNode: shopSphereNode,
    );

    if (isPendingApplication) {
      await _bindUserTelemetry(uid);

      try {
        await analyticsService.setUserContext(
          appKey: _appKey,
          appLabel: _appTitle,
          uid: uid,
          role: 'Calon Penjual (Pending)',
        );
        await analyticsService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'seller_pending_login_success',
          route: _routeName,
          params: <String, Object?>{
            'uid': uid,
            'method': 'email_password',
            'status': 'pending_approval',
          },
        );
      } catch (_) {}

      await AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.info,
        message:
            'Login berhasil untuk pengaju penjual uid $uid (menunggu approval).',
        extra: {'uid': uid, 'email': email, 'isPendingApplication': true},
      );

      if (!mounted) return;
      _showSnackBar(
        'Login berhasil. Pengajuan toko Anda sedang diproses / menunggu persetujuan.',
      );
      _navigateAfterSuccess();
      return;
    }

    // 3. Bukan penjual, bukan pekerja seller, dan bukan pengaju toko -> Gagalkan login
    final rejectMessage = (accessResult.rejectMessage ?? '').trim().isNotEmpty
        ? accessResult.rejectMessage!.trim()
        : _defaultNotSellerMessage;

    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.warning,
      message: 'Login Seller gagal/ditolak: $rejectMessage',
      extra: {
        'uid': uid,
        'email': email,
        'isSellerWorker': accessResult.isSellerWorker,
        'isMatrixVerified': accessResult.isMatrixVerified,
        'shopId': accessResult.shopId,
        'isPendingApplication': false,
      },
    );

    try {
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'auth_login_failed',
        route: _routeName,
        params: <String, Object?>{
          'error_code': 'not_seller_or_worker',
          'uid': uid,
        },
      );
    } catch (_) {}

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;
    await _showNotSellerDialog(rejectMessage);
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
      await _handleLogin();
    } on FirebaseAuthException catch (e, stack) {
      await _reportFailure(
        reason: 'seller_login_auth_exception',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'email': email, 'code': e.code},
      );
      try {
        await analyticsService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_login_failed',
          route: _routeName,
          params: <String, Object?>{'error_code': e.code},
        );
      } catch (_) {}
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await _reportFailure(
        reason: 'seller_login_error',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'email': email},
      );
      try {
        await analyticsService.logEvent(
          appKey: _appKey,
          appLabel: _appTitle,
          eventName: 'auth_login_failed',
          route: _routeName,
          params: <String, Object?>{'error_code': 'unknown'},
        );
      } catch (_) {}
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Masuk ke Seller Sphere'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.storefront_rounded,
                          size: 36,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Masuk ke Seller Sphere',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Khusus akun pekerja/pemilik Seller yang telah disetujui atau sedang mengajukan toko.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Field input Email
                    TextFormField(
                      key: const ValueKey('seller_email_field'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'nama@email.com',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty) {
                          return 'Email wajib diisi';
                        }
                        final emailRegex = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        );
                        if (!emailRegex.hasMatch(email)) {
                          return 'Masukkan format email yang valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Field input Kata Sandi
                    TextFormField(
                      key: const ValueKey('seller_password_field'),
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
                            : const Text(
                                'Masuk Seller',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Belum punya toko terdaftar?'),
                        TextButton(
                          onPressed: _isLoading ? null : _openShopRegistration,
                          child: const Text(
                            'Daftar Toko',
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
