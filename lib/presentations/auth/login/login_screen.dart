import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class LoginScreen extends StatefulWidget {
  final String title;
  final String portalLabel;
  final String successRoute;
  final VoidCallback? onBack;
  final VoidCallback? onSwitchPortal;
  final bool showLoginOptions;
  final bool showLoginMethods;
  final String? forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? shopRegisterRoute;

  const LoginScreen({
    super.key,
    this.title = 'Login MatrixSphere',
    this.portalLabel = 'MatrixSphere',
    this.successRoute = '/home',
    this.onBack,
    this.onSwitchPortal,
    this.showLoginOptions = false,
    this.showLoginMethods = false,
    this.forgotPasswordRoute,
    this.userRegisterRoute,
    this.shopRegisterRoute,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final MatrixRoleGuard _roleGuard = MatrixRoleGuard();
  final UnifiedService _unifiedService = UnifiedService.instance;

  bool _isLoading = false;
  String? _errorMessage;
  String _loginMethod = 'email';

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute('/login');
    unawaited(
      _unifiedService.logScreenView(
        appKey: MatrixAppSource.matrixSphere.key,
        appLabel: MatrixAppSource.matrixSphere.label,
        screenName: 'login_screen',
        screenClass: 'LoginScreen',
      ),
    );
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password tidak sesuai.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba lagi beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi jaringan bermasalah. Periksa internet Anda.';
      default:
        return e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Gagal masuk (${e.code}).';
    }
  }

  Future<void> _handleSubmit(String identifier, String password) async {
    if (_loginMethod != 'email') {
      setState(() {
        _errorMessage = 'Metode SSO / ID belum diaktifkan. Gunakan Email.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: identifier,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw StateError('Sesi pengguna tidak ditemukan setelah login.');
      }

      // Evaluasi akses RTDB (uid_access, matrixActive, minimal 3 divisi)
      final guardResult = await _roleGuard.evaluateMatrixAccess(
        signOutOnReject: true,
      );

      if (!guardResult.isAllowed) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = guardResult.rejectMessage ??
              'Akses ditolak: akun Anda belum memenuhi syarat MatrixRoleGuard.';
        });
        return;
      }

      await _unifiedService.bindUser(
        user.uid,
        app: MatrixAppSource.matrixSphere,
      );
      await _unifiedService.setUserContext(
        appKey: MatrixAppSource.matrixSphere.key,
        appLabel: MatrixAppSource.matrixSphere.label,
        uid: user.uid,
      );
      await _unifiedService.logEvent(
        appKey: MatrixAppSource.matrixSphere.key,
        appLabel: MatrixAppSource.matrixSphere.label,
        eventName: 'matrix_login_success',
        route: '/login',
        params: <String, Object?>{'portal': widget.portalLabel},
      );

      if (!mounted) return;
      context.go(widget.successRoute);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _mapFirebaseAuthError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan saat login: $e';
      });
    }
  }

  void _handleOpenRoute(String route) {
    if (route.trim().isEmpty) return;
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        title: widget.title,
        onBack: widget.onBack ?? (canPop ? () => Navigator.of(context).pop() : null),
      ),
      body: SafeArea(
        child: LoginBody(
          portalLabel: widget.portalLabel,
          isLoading: _isLoading,
          errorMessage: _errorMessage,
          onDismissError: () {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
          onSubmit: _handleSubmit,
          onSelectLoginMethod: (method) {
            setState(() {
              _loginMethod = method;
              _errorMessage = null;
            });
          },
          onOpenRoute: _handleOpenRoute,
          onSwitchPortal: widget.onSwitchPortal,
          showLoginOptions: widget.showLoginOptions,
          showLoginMethods: widget.showLoginMethods,
          enableLogin: true,
          forgotPasswordRoute: widget.forgotPasswordRoute,
          userRegisterRoute: widget.userRegisterRoute,
          shopRegisterRoute: widget.shopRegisterRoute,
        ),
      ),
    );
  }
}
