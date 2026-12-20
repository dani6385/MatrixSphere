// D:/matrixsphere/lib/presentations/auth/login/login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:matrix_sphere/presentations/auth/login/widgets/login_appbar.dart';
import 'package:matrix_sphere/presentations/auth/login/widgets/login_body.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/navigations/shop_role_guard.dart';

class ShopUserLoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const ShopUserLoginScreen({super.key, this.onLoginSuccess});

  @override
  State<ShopUserLoginScreen> createState() => _ShopUserLoginScreenState();
}

class _ShopUserLoginScreenState extends State<ShopUserLoginScreen> {
  final ShopRoleGuard _roleGuard = ShopRoleGuard();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    matrixRejectMessageNotifier.addListener(_onRouterRejectMessage);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onRouterRejectMessage(),
    );
    UnifiedService.instance.setCurrentRoute('/login');
    unawaited(
      UnifiedService.instance
          .logScreenView(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            screenName: 'login_screen',
            screenClass: 'ShopUserLoginScreen',
          )
          .then(
            (_) => UnifiedService.instance.recordLog(
              app: MatrixAppSource.shopSphere,
              level: TelemetryLogLevel.info,
              message: 'Membuka ShopUserLoginScreen',
            ),
          )
          .catchError((_) {}),
    );
  }

  void _onRouterRejectMessage() {
    final msg = consumeMatrixRejectMessage();
    if (msg == null || msg.trim().isEmpty || !mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = msg.trim();
    });
  }

  @override
  void dispose() {
    matrixRejectMessageNotifier.removeListener(_onRouterRejectMessage);
    super.dispose();
  }

  String _mapAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email/username atau password tidak sesuai.';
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

  void _clearError() {
    if (_errorMessage != null && mounted) {
      setState(() => _errorMessage = null);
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
      unawaited(
        UnifiedService.instance
            .recordLog(
              app: MatrixAppSource.shopSphere,
              level: TelemetryLogLevel.error,
              message: 'Login dibatalkan: Firebase belum terinisialisasi.',
            )
            .catchError((_) {}),
      );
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

      String? rejectReason;
      final allowed = await _roleGuard.verifyShopAccess(
        onRejected: (msg) {
          rejectReason = msg;
          debugPrint('Akses Shop Sphere ditolak: $msg');
        },
      );

      if (!allowed) {
        final rejectText = (rejectReason ?? '').trim().isNotEmpty
            ? rejectReason!.trim()
            : 'Maaf, Anda tidak terdaftar sebagai anggota Shop Sphere.';

        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = rejectText;
        });

        unawaited(
          UnifiedService.instance
              .logEvent(
                appKey: MatrixAppSource.shopSphere.key,
                appLabel: MatrixAppSource.shopSphere.label,
                eventName: 'login_rejected_not_member',
                params: <String, Object?>{
                  'uid': user.uid,
                  'is_seller_worker': false,
                },
              )
              .then(
                (_) => UnifiedService.instance.recordLog(
                  app: MatrixAppSource.shopSphere,
                  level: TelemetryLogLevel.warning,
                  message: 'Login ditolak (bukan anggota): ${user.uid}',
                ),
              )
              .catchError((_) {}),
        );
        return;
      }

      matrixSessionAuth.bindIdentity(
        shopUid: user.uid,
        email: user.email,
        loginMethod: 'emailPassword',
      );

      final displayLabel = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (user.email ?? user.uid);

      unawaited(
        UnifiedService.instance
            .bindUser(user.uid, app: MatrixAppSource.shopSphere)
            .then(
              (_) => UnifiedService.instance.setUserContext(
                appKey: MatrixAppSource.shopSphere.key,
                appLabel: MatrixAppSource.shopSphere.label,
                uid: user.uid,
              ),
            )
            .then(
              (_) => UnifiedService.instance.logEvent(
                appKey: MatrixAppSource.shopSphere.key,
                appLabel: MatrixAppSource.shopSphere.label,
                eventName: 'login_success',
                params: <String, Object?>{
                  'auth_mode': 'firebase_email_password',
                  'uid': user.uid,
                  'role': 'shop_user',
                },
              ),
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.shopSphere,
                level: TelemetryLogLevel.info,
                message: 'Login berhasil: $displayLabel (${user.uid})',
              ),
            )
            .catchError((_) {}),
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
        UnifiedService.instance
            .logEvent(
              appKey: MatrixAppSource.shopSphere.key,
              appLabel: MatrixAppSource.shopSphere.label,
              eventName: 'login_failed',
              params: <String, Object?>{
                'auth_mode': 'firebase_email_password',
                'code': e.code,
              },
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.shopSphere,
                level: TelemetryLogLevel.warning,
                message: 'Login Firebase gagal (${e.code}) untuk: $email',
                error: e,
                stackTrace: stackTrace,
              ),
            )
            .catchError((_) {}),
      );
    } on TimeoutException catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Waktu permintaan login habis. Coba lagi.';
      });

      unawaited(
        UnifiedService.instance
            .logEvent(
              appKey: MatrixAppSource.shopSphere.key,
              appLabel: MatrixAppSource.shopSphere.label,
              eventName: 'login_timeout',
              params: <String, Object?>{'auth_mode': 'firebase_email_password'},
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.shopSphere,
                level: TelemetryLogLevel.error,
                message: 'Timeout login Firebase untuk: $email',
                error: e,
                stackTrace: stackTrace,
              ),
            )
            .catchError((_) {}),
      );
    } catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan saat memproses login.';
      });

      unawaited(
        UnifiedService.instance
            .recordCrash(
              app: MatrixAppSource.shopSphere,
              error: e,
              stackTrace: stackTrace,
              reason: 'Error tak terduga saat login Firebase untuk: $email',
              fatal: false,
            )
            .catchError((_) {}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        title: 'Login Shop Sphere',
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: SafeArea(
        child: LoginBody(
          isLoading: _isLoading,
          errorMessage: _errorMessage,
          onDismissError: _clearError,
          onSubmit: _handleLogin,
        ),
      ),
    );
  }
}