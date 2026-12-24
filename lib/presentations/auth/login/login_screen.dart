// D:/matrixsphere/lib/presentations/auth/login/login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';

import 'data/login_data.dart';
import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final MatrixAppSource appSource;
  final String initialRoute;
  final bool allowHardcodedFallback;

  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.appSource = MatrixAppSource.matrixSphere,
    this.initialRoute = '/',
    this.allowHardcodedFallback = true,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  String? _errorMessage;

  void _clearError() {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _handleLogin(String identifier, String password) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final trimmedEmail = identifier.trim();

    try {
      User? user;
      try {
        final credential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(
              email: trimmedEmail,
              password: password,
            );
        user = credential.user;
      } on FirebaseAuthException catch (e) {
        final validHardcoded = widget.allowHardcodedFallback &&
            LoginData.verifyCredentials(
              email: trimmedEmail,
              password: password,
            );

        if (!validHardcoded) {
          setState(() {
            _errorMessage = e.message ?? 'Email atau password tidak valid.';
          });
          unawaited(
            UnifiedService.instance.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.error,
              message: 'Login gagal',
              extra: <String, dynamic>{
                'email': trimmedEmail,
                'code': e.code,
                'screen': 'LoginScreen',
              },
            ),
          );
          return;
        }
      }

      final identity = user?.uid ?? trimmedEmail;
      unawaited(
        UnifiedService.instance.bindUser(
          identity,
          app: widget.appSource,
        ),
      );
      unawaited(
        UnifiedService.instance.recordLog(
          app: widget.appSource,
          level: TelemetryLogLevel.info,
          message: 'Login berhasil',
          extra: <String, dynamic>{
            'email': trimmedEmail,
            'uid': user?.uid,
            'mode': user != null ? 'firebase_auth' : 'hardcoded_fallback',
            'screen': 'LoginScreen',
          },
        ),
      );

      if (!mounted) return;

      if (widget.onLoginSuccess != null) {
        widget.onLoginSuccess!();
      } else {
        context.go(widget.initialRoute);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat masuk: $e';
      });
      unawaited(
        UnifiedService.instance.recordLog(
          app: widget.appSource,
          level: TelemetryLogLevel.error,
          message: 'Exception saat login',
          extra: <String, dynamic>{
            'email': trimmedEmail,
            'error': e.toString(),
            'screen': 'LoginScreen',
          },
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final config = LoginData.configFor(widget.appSource);

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        appSource: widget.appSource,
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: LoginBody(
        appSource: widget.appSource,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onDismissError: _clearError,
        onSubmit: _handleLogin,
        forgotPasswordRoute: config.forgotPasswordRoute,
        userRegisterRoute: config.userRegisterRoute,
        shopRegisterRoute: config.shopRegisterRoute,
        showLoginMethods: config.showLoginMethods,
        enableForgotPassword: config.enableForgotPassword,
        enableLogin: config.enableLogin,
      ),
    );
  }
}
