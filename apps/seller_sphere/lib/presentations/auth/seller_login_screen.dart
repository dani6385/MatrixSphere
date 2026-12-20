// D:\matrixsphere\lib\presentations\auth\login\login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:matrix_sphere/presentations/auth/login/widgets/login_appbar.dart';
import 'package:matrix_sphere/presentations/auth/login/widgets/login_body.dart';
import 'package:shared_services/shared_services.dart';


class SellerLoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const SellerLoginScreen({super.key, this.onLoginSuccess});

  @override
  State<SellerLoginScreen> createState() => _SellerLoginScreenState();
}

class _SellerLoginScreenState extends State<SellerLoginScreen> {
  final MatrixRoleGuard _roleGuard = MatrixRoleGuard(logger: logger);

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
            appKey: MatrixAppSource.matrixSphere.key,
            appLabel: MatrixAppSource.matrixSphere.label,
            screenName: 'login_screen',
            screenClass: 'SellerLoginScreen',
          )
          .then(
            (_) => UnifiedService.instance.recordLog(
              app: MatrixAppSource.matrixSphere,
              level: TelemetryLogLevel.info,
              message: 'Membuka SellerLoginScreen',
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
              app: MatrixAppSource.matrixSphere,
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

      final guardResult = await _roleGuard
          .evaluateMatrixAccess(signOutOnReject: true)
          .timeout(const Duration(seconds: 15));

      if (!guardResult.isAllowed) {
        final rejectText = (guardResult.rejectMessage ?? '').trim().isNotEmpty
            ? guardResult.rejectMessage!.trim()
            : 'Maaf, Anda tidak terdaftar sebagai anggota Matrix Sphere.';

        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = rejectText;
        });

        unawaited(
          UnifiedService.instance
              .logEvent(
                appKey: MatrixAppSource.matrixSphere.key,
                appLabel: MatrixAppSource.matrixSphere.label,
                eventName: 'login_rejected_not_member',
                params: <String, Object?>{
                  'uid': user.uid,
                  'is_seller_worker': guardResult.isSellerWorker,
                },
              )
              .then(
                (_) => UnifiedService.instance.recordLog(
                  app: MatrixAppSource.matrixSphere,
                  level: TelemetryLogLevel.warning,
                  message: 'Login ditolak (bukan anggota): ${user.uid}',
                ),
              )
              .catchError((_) {}),
        );
        return;
      }

      final displayLabel = (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (user.email ?? user.uid);

      unawaited(
        UnifiedService.instance
            .bindUser(user.uid, app: MatrixAppSource.matrixSphere)
            .then(
              (_) => UnifiedService.instance.setUserContext(
                appKey: MatrixAppSource.matrixSphere.key,
                appLabel: MatrixAppSource.matrixSphere.label,
                uid: user.uid,
              ),
            )
            .then(
              (_) => UnifiedService.instance.logEvent(
                appKey: MatrixAppSource.matrixSphere.key,
                appLabel: MatrixAppSource.matrixSphere.label,
                eventName: 'login_success',
                params: <String, Object?>{
                  'auth_mode': 'firebase_email_password',
                  'uid': user.uid,
                  'role': guardResult.role ?? 'matrix_staff',
                },
              ),
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.matrixSphere,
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
              appKey: MatrixAppSource.matrixSphere.key,
              appLabel: MatrixAppSource.matrixSphere.label,
              eventName: 'login_failed',
              params: <String, Object?>{
                'auth_mode': 'firebase_email_password',
                'code': e.code,
              },
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.matrixSphere,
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
              appKey: MatrixAppSource.matrixSphere.key,
              appLabel: MatrixAppSource.matrixSphere.label,
              eventName: 'login_timeout',
              params: <String, Object?>{'auth_mode': 'firebase_email_password'},
            )
            .then(
              (_) => UnifiedService.instance.recordLog(
                app: MatrixAppSource.matrixSphere,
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
              app: MatrixAppSource.matrixSphere,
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
        title: 'Login MatrixSphere',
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
