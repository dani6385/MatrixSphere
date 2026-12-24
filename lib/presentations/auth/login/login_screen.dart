// D:/matrixsphere/lib/presentations/auth/login/login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class _LoginCapabilities {
  final bool showLoginOptions;
  final bool showLoginMethods;
  final bool enableForgotPassword;
  final bool enableLogin;
  final bool enableUserRegistration;
  final bool enableShopRegistration;
  final String? forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? shopRegisterRoute;

  const _LoginCapabilities({
    this.enableForgotPassword = true,
    this.enableUserRegistration = false,
    this.enableShopRegistration = false,
    this.userRegisterRoute,
    this.shopRegisterRoute,
  }) : forgotPasswordRoute = '/reset-password', enableLogin = true, showLoginMethods = true, showLoginOptions = false;
}

class _LoginPortalView {
  final String label;
  final String initialRoute;
  final Color accentColor;
  final _LoginCapabilities capabilities;

  const _LoginPortalView({
    required this.label,
    required this.initialRoute,
    required this.accentColor,
    required this.capabilities,
  });

  factory _LoginPortalView.fromAppSource(
    MatrixAppSource appSource, {
    required ColorScheme colorScheme,
    required String initialRoute,
  }) {
    switch (appSource) {
      case MatrixAppSource.shopSphere:
        return _LoginPortalView(
          label: 'Shop Sphere',
          initialRoute: initialRoute,
          accentColor: colorScheme.primary,
          capabilities: const _LoginCapabilities(
            enableUserRegistration: true,
            userRegisterRoute: '/user-registration',
          ),
        );
      case MatrixAppSource.sellerSphere:
        return _LoginPortalView(
          label: 'Seller Sphere',
          initialRoute: initialRoute,
          accentColor: colorScheme.primary,
          capabilities: const _LoginCapabilities(
            enableShopRegistration: true,
            shopRegisterRoute: '/shop-registration',
          ),
        );
      case MatrixAppSource.adminMikrotik:
        return _LoginPortalView(
          label: 'Admin Mikrotik',
          initialRoute: initialRoute,
          accentColor: colorScheme.primary,
          capabilities: const _LoginCapabilities(
            enableForgotPassword: false,
          ),
        );
      case MatrixAppSource.clientConnect:
        return _LoginPortalView(
          label: 'Client Connect',
          initialRoute: initialRoute,
          accentColor: colorScheme.primary,
          capabilities: const _LoginCapabilities(
            enableForgotPassword: false,
          ),
        );
      case MatrixAppSource.matrixSphere:
        return _LoginPortalView(
          label: 'MatrixSphere',
          initialRoute: initialRoute,
          accentColor: colorScheme.primary,
          capabilities: const _LoginCapabilities(),
        );
    }
  }
}

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final MatrixAppSource appSource;
  final String initialRoute;

  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.appSource = MatrixAppSource.matrixSphere,
    this.initialRoute = '/',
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

    final email = identifier.trim();

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;

      if (user != null) {
        unawaited(
          UnifiedService.instance.bindUser(user.uid, app: widget.appSource),
        );
      }

      unawaited(
        UnifiedService.instance.recordLog(
          app: widget.appSource,
          level: TelemetryLogLevel.info,
          message: 'Login berhasil',
          extra: <String, dynamic>{
            'email': email,
            'uid': user?.uid,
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
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message ?? 'Email atau password tidak valid.';
      });
      unawaited(
        UnifiedService.instance.recordLog(
          app: widget.appSource,
          level: TelemetryLogLevel.error,
          message: 'Login gagal',
          extra: <String, dynamic>{
            'email': email,
            'code': e.code,
            'screen': 'LoginScreen',
          },
        ),
      );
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
            'email': email,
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
    final portalView = _LoginPortalView.fromAppSource(
      widget.appSource,
      colorScheme: colorScheme,
      initialRoute: widget.initialRoute,
    );

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        title: 'Login ${portalView.label}',
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: LoginBody(
        portal: portalView,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onDismissError: _clearError,
        onSubmit: _handleLogin,
        onOpenRoute: (route) => context.push(route),
      ),
    );
  }
}
