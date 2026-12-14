// matrixsphere/apps/seller_sphere/lib/presentations/auth/Registrations/seller_shop_regitration_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

class SellerShopRegistrationScreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onRegistrationSuccess;
  final VoidCallback? onBackToLogin;

  const SellerShopRegistrationScreen({
    super.key,
    this.usersPath = 'users',
    this.onRegistrationSuccess,
    this.onBackToLogin,
  });

  @override
  State<SellerShopRegistrationScreen> createState() =>
      _SellerShopRegistrationScreenState();
}

class _SellerShopRegistrationScreenState
    extends State<SellerShopRegistrationScreen> {
  static const String _appKey = 'seller_sphere';
  static const String _appTitle = 'Seller Sphere';
  static const String _packageName = 'com.seller.sphere';
  static const String _routeName = '/auth/shopId/register';
  static const String _matrixApprovalsPath = 'matrix_shop_approvals';

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _shopCategoryController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = true;

  @override
  void initState() {
    super.initState();
    AppTelemetryService.instance.setCurrentRoute(_routeName);
    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.sellerSphere,
        level: TelemetryLogLevel.info,
        message: 'SellerShopRegistrationScreen dibuka',
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _shopNameController.dispose();
    _shopCategoryController.dispose();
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
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'operation-not-allowed':
        return 'Registrasi email/kata sandi belum diaktifkan di Firebase.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return e.message ?? 'Terjadi kesalahan saat registrasi (${e.code}).';
    }
  }

  Future<void> _bindUserTelemetry(String uid) async {
    await crashlyticsService.setUserIdentifier(uid);
    await crashlyticsService.setCustomKey('app_name', _appKey);
    await crashlyticsService.setCustomKey('app_key', _appKey);
    await crashlyticsService.setCustomKey('app_label', _appTitle);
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
      source: 'SellerShopRegistrationScreen:$reason',
      error: error,
      stackTrace: effectiveStack,
    );
  }

  /// Menyimpan pengajuan toko berdasarkan `$uid` saat status masih `pending`.
  /// `shopId` baru akan diterbitkan oleh MatrixSphere setelah di-approve.
  Future<void> _syncPendingShopApplicationToRtdb(
    User user, {
    required String displayName,
    required String shopName,
    String? shopCategory,
    String? phoneNumber,
  }) async {
    final uid = user.uid;
    final nowIso = DateTime.now().toIso8601String();
    final cleanName = displayName.trim();
    final cleanShopName = shopName.trim();
    final cleanCategory = (shopCategory ?? '').trim();

    final approvalPayload = <String, Object?>{
      'uid': uid,
      'ownerUid': uid,
      'ownerName': cleanName,
      'ownerEmail': user.email ?? '',
      if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
        'phoneNumber': phoneNumber.trim(),
      'shopName': cleanShopName,
      if (cleanCategory.isNotEmpty) 'shopCategory': cleanCategory,
      'shopId': null,
      'approvalStatus': 'pending',
      'verificationStatus': 'Menunggu Approval MatrixSphere',
      'isMatrixApproved': false,
      'isMatrixVerified': false,
      'matrixAccess': 'pending',
      'submittedAt': nowIso,
      'updatedAt': nowIso,
    };

    final userPayload = <String, Object?>{
      'uid': uid,
      'email': user.email ?? '',
      'displayName': cleanName,
      if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
        'phoneNumber': phoneNumber.trim(),
      'isActive': true,
      'hasShopAccount': true,
      'hasShopSphereAccount': true,
      'hasSellerAccount': true,
      'isSellerMember': true,
      'shopId': null,
      'shopName': cleanShopName,
      'role': 'Calon Seller',
      'roles': <String, Object?>{'isShopMember': true, 'isSellerMember': true},
      'approvalStatus': 'pending',
      'verificationStatus': 'Menunggu Approval MatrixSphere',
      'isMatrixApproved': false,
      'isMatrixVerified': false,
      'matrixAccess': 'pending',
      'updatedAt': nowIso,
      'createdAt': nowIso,
    };

    await rtdbService.updateData('${widget.usersPath}/$uid', userPayload);
    await rtdbService.updateData('shop_sphere/$uid', <String, Object?>{
      'uid': uid,
      'displayName': cleanName,
      'email': user.email ?? '',
      if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
        'phoneNumber': phoneNumber.trim(),
      'shopId': null,
      'shopName': cleanShopName,
      'isActive': true,
      'joinedAt': nowIso,
      'updatedAt': nowIso,
    });
    await rtdbService.updateData('$_matrixApprovalsPath/$uid', approvalPayload);
  }

  Future<void> _handleRegistration() async {
    final fullName = _nameController.text.trim();
    final shopName = _shopNameController.text.trim();
    final shopCategory = _shopCategoryController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    await crashlyticsService.log(
      'SellerShopRegistrationScreen: pengajuan toko "$shopName" ($email)',
    );
    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message: 'Mengajukan toko baru di Seller Sphere (menunggu MatrixSphere)',
      extra: {'email': email, 'shopName': shopName},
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

    await _bindUserTelemetry(user.uid);
    await user.updateDisplayName(fullName);
    await _syncPendingShopApplicationToRtdb(
      user,
      displayName: fullName,
      shopName: shopName,
      shopCategory: shopCategory,
      phoneNumber: phone,
    );

    try {
      await analyticsService.setUserContext(
        appKey: _appKey,
        appLabel: _appTitle,
        uid: user.uid,
        role: 'Pending Seller',
      );
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'shop_application_submitted',
        route: _routeName,
        params: <String, Object?>{
          'uid': user.uid,
          'shop_name': shopName,
          'approval_status': 'pending',
          'has_phone': phone.isNotEmpty,
        },
      );
    } catch (_) {}

    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message:
          'Pengajuan toko "$shopName" tersimpan dengan uid ${user.uid}, menunggu approval MatrixSphere',
      extra: {'uid': user.uid, 'shopName': shopName},
    );

    if (!mounted) return;
    _showSnackBar(
      'Pengajuan toko "$shopName" terkirim! Menunggu approval MatrixSphere.',
    );
    _navigateToHomeForApprovalStatus();
  }

  void _navigateToHomeForApprovalStatus() {
    if (!mounted) return;
    if (widget.onRegistrationSuccess != null) {
      widget.onRegistrationSuccess!();
      return;
    }
    AppNavigation.goToHome(context);
  }

  void _handleBackToLogin() {
    if (widget.onBackToLogin != null) {
      widget.onBackToLogin!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    } else {
      AppNavigation.pushToLogin(context);
    }
  }

  Future<void> _submitRegistration() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_agreedToTerms) {
      _showSnackBar(
        'Silakan setujui syarat & ketentuan penggunaan terlebih dahulu.',
        isError: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    try {
      await _handleRegistration();
    } on FirebaseAuthException catch (e, stack) {
      await _reportFailure(
        reason: 'seller_shop_registration_auth_exception',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'email': email, 'code': e.code},
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await _reportFailure(
        reason: 'seller_shop_registration_error',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'email': email},
      );
      _showSnackBar('Terjadi kesalahan saat mendaftar: $e', isError: true);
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
        title: const Text('Ajukan Toko Seller Sphere'),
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
                      child: Icon(
                        Icons.storefront_rounded,
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Daftar & Ajukan Toko',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Setelah pengajuan dikirim, toko akan menunggu approval MatrixSphere dan Anda akan diarahkan ke Home untuk memantau statusnya.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 28),

                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap Pemilik / Pengaju',
                        hintText: 'Contoh: Budi Santoso',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Nama lengkap wajib diisi';
                        }
                        if (text.length < 3) {
                          return 'Nama lengkap minimal 3 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _shopNameController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Toko',
                        hintText: 'Contoh: Toko Berkah Jaya',
                        prefixIcon: Icon(Icons.store_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Nama toko wajib diisi';
                        }
                        if (text.length < 3) {
                          return 'Nama toko minimal 3 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _shopCategoryController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Toko (Opsional)',
                        hintText: 'Contoh: Fashion, Elektronik, Kuliner',
                        prefixIcon: Icon(Icons.category_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Alamat Email',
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

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        labelText: 'Nomor WhatsApp / Telepon (Opsional)',
                        hintText: '081234567890',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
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
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submitRegistration(),
                      decoration: InputDecoration(
                        labelText: 'Konfirmasi Kata Sandi',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Konfirmasi kata sandi wajib diisi';
                        }
                        if (value != _passwordController.text) {
                          return 'Konfirmasi kata sandi tidak cocok';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    CheckboxListTile(
                      value: _agreedToTerms,
                      onChanged: _isLoading
                          ? null
                          : (val) {
                              setState(() {
                                _agreedToTerms = val ?? false;
                              });
                            },
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Saya menyetujui syarat, ketentuan, dan proses approval toko oleh MatrixSphere.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitRegistration,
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
                                'Kirim Pengajuan Toko',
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
                        const Text('Sudah memiliki akun?'),
                        TextButton(
                          onPressed: _isLoading ? null : _handleBackToLogin,
                          child: const Text(
                            'Masuk di Sini',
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
