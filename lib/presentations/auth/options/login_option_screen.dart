// matrixsphere/lib/presentations/auth/options/login_option_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_option_appbar.dart';
import 'widgets/login_option_body.dart';

// Sesuaikan import berikut dengan lokasi file proyek Anda:
// import 'package:matrixsphere/services/matrix_session_auth.dart';
// import 'package:matrixsphere/services/shop_sphere_bindings.dart';
// import 'package:matrixsphere/services/unified_service.dart';

class LoginOptionScreen extends StatefulWidget {
  const LoginOptionScreen({super.key, required Null Function() onSuccess});

  @override
  State<LoginOptionScreen> createState() => _LoginOptionScreenState();
}

class _LoginOptionScreenState extends State<LoginOptionScreen> {
  bool _isLoading = false;

  Future<void> _handleOption(
    BuildContext context,
    LoginOptionType option,
  ) async {
    if (_isLoading) return;

    switch (option) {
      case LoginOptionType.emailPassword:
        final result = await context.push('/login');
        if (!context.mounted) return;
        await _finalizeLoginFlow(loginMethod: 'emailPassword', result: result);

      case LoginOptionType.otp:
        final result = await context.push('/verification');
        if (!context.mounted) return;
        await _finalizeLoginFlow(loginMethod: 'otp', result: result);

      case LoginOptionType.biometric:
        await _handleBiometricLogin();

      case LoginOptionType.sso:
        await _handleSsoLogin();
    }
  }

  Future<void> _handleBiometricLogin() async {
    // 1. Jalankan autentikasi biometrik lokal (local_auth) di sini.
    // 2. Jika sukses, ambil shopUid sesi tersimpan lalu panggil _bindAndVerifyShopUid.
    _showMessage('Autentikasi biometrik belum diaktifkan pada perangkat ini.');
  }

  Future<void> _handleSsoLogin() async {
    // 1. Jalankan provider SSO (misalnya Google Sign-In) -> FirebaseAuth.
    // 2. Ambil user.uid sebagai shopUid lalu panggil _bindAndVerifyShopUid.
    _showMessage('SSO belum dikonfigurasi untuk MatrixSphere.');
  }

  Future<void> _finalizeLoginFlow({
    required String loginMethod,
    Object? result,
  }) async {
    // Jika halaman /login atau /verification mengembalikan shopUid via Map/String,
    // pakai itu; jika tidak, fallback ke FirebaseAuth currentUser.uid.
    String? shopUid;
    String? email;

    if (result is Map) {
      shopUid = result['shopUid']?.toString().trim();
      email = result['email']?.toString().trim();
    } else if (result is String && result.trim().isNotEmpty) {
      shopUid = result.trim();
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    shopUid = (shopUid != null && shopUid.isNotEmpty)
        ? shopUid
        : currentUser?.uid;
    email = (email != null && email.isNotEmpty) ? email : currentUser?.email;

    if (shopUid == null || shopUid.isEmpty) {
      return;
    }

    await _bindAndVerifyShopUid(
      shopUid: shopUid,
      email: email,
      loginMethod: loginMethod,
    );
  }

  Future<void> _bindAndVerifyShopUid({
    required String shopUid,
    required String loginMethod,
    String? email,
  }) async {
    setState(() => _isLoading = true);

    try {
      final userMap = await UnifiedService.instance.readUserByShopUid(shopUid);
      final bindings = ShopSphereBindings.fromMap(
        shopUid: shopUid,
        userMap: userMap,
      );
      await UnifiedService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'Bind identitas shopUid berhasil',
        extra: <String, dynamic>{
          'shopUid': bindings.shopUid,
          'hasShopId': bindings.shopId != null,
          'hasSellerEmployeeId': bindings.sellerEmployeeId != null,
          'hasMatrixEmployeeId': bindings.matrixEmployeeId != null,
        },
      );

      if (!bindings.hasMatrixAccess) {
        // Hindari sesi MatrixSphere nyangkut jika akun tidak punya matrixEmployeeId
        // matrixSessionAuth.signOutSession();
        // await FirebaseAuth.instance.signOut();

        final roleHint = bindings.shopId != null
            ? 'Akun ini memiliki shopId (${bindings.shopId}), tetapi bukan pekerja Matrix.'
            : 'Akun ini belum memiliki matrixEmployeeId.';
        _showMessage('Akses MatrixSphere ditolak. $roleHint');
        return;
      }

      if (!mounted) return;
      context.go('/home');
    } catch (e) {
      _showMessage('Gagal memuat bindings akun ($loginMethod): $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LoginOptionAppBar(
        onHelp: () {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Bantuan Masuk'),
              content: const Text(
                'Masuk menggunakan akun Shop Sphere (shopUid). Akses MatrixSphere '
                'memerlukan binding matrixEmployeeId yang aktif.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        },
      ),
      body: LoginOptionBody(
        appName: 'MatrixSphere',
        activeSessionHint:
            'Identitas Shop Sphere (shopUid) • MatrixSessionAuth',
        isLoading: _isLoading,
        showBiometric: true,
        isBiometricAvailable: true,
        onSelectOption: (option) => _handleOption(context, option),
        onForgotPassword: () => context.push('/reset-password'),
      ),
    );
  }
}
