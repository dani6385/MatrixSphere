import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/matrix_login_body.dart';
import 'widgets/matrix_login_metod.dart';

class MatrixLoginScreen extends StatefulWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onLogoutSuccess;
  final void Function(BuildContext context, UserCredential? credential)?
  onLoginSuccess;

  const MatrixLoginScreen({
    super.key,
    this.onOpenLogin,
    this.onLogoutSuccess,
    this.onLoginSuccess,
  });

  @override
  State<MatrixLoginScreen> createState() => _MatrixLoginScreenState();
}

class _MatrixLoginScreenState extends State<MatrixLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    AppTelemetryService.instance.setCurrentRoute('/login');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onOpenLogin?.call();
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onLoginSuccess(UserCredential? credential) {
    final user = credential?.user;
    if (user == null || !mounted) return;

    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'Login berhasil pada MatrixLoginScreen',
        extra: {
          'uid': user.uid,
          'provider': user.providerData.isNotEmpty
              ? user.providerData.first.providerId
              : 'unknown',
        },
      ),
    );
    unawaited(crashlyticsService.setUserIdentifier(user.uid));
    unawaited(crashlyticsService.setCustomKey('app_name', 'matrix_sphere'));
    unawaited(
      crashlyticsService.log('MatrixLoginScreen: login sukses (${user.uid})'),
    );

    _showMessage(
      'Selamat datang, ${user.displayName ?? user.email ?? user.phoneNumber ?? "User"}!',
    );

    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!.call(context, credential);
    } else {
      AppNavigation.goToHome(context);
    }
  }

  MatrixLoginMethod get _loginMethod => MatrixLoginMethod(
    context: context,
    auth: _auth,
    formKey: _formKey,
    identifierController: _identifierController,
    passwordController: _passwordController,
    isMounted: () => mounted,
    onLoadingChanged: (loading) {
      if (mounted) setState(() => _isLoading = loading);
    },
    onShowMessage: _showMessage,
    onLoginSuccess: _onLoginSuccess,
    onNavigateToRegistration: (ctx, uid) async {
      if (!mounted || !ctx.mounted) return;
      await AppNavigation.pushToUserRegistration(
        ctx,
        targetUid: uid.isNotEmpty ? uid : null,
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: MatrixLoginBody(
        formKey: _formKey,
        identifierController: _identifierController,
        passwordController: _passwordController,
        isLoading: _isLoading,
        obscurePassword: _obscurePassword,
        onToggleObscure: () {
          setState(() => _obscurePassword = !_obscurePassword);
        },
        onEmailUsernameLogin: _loginMethod.loginWithEmailOrUsername,
        onPhoneLoginTap: _loginMethod.showPhoneLoginPopup,
        onGoogleLoginTap: _loginMethod.loginWithGoogle,
        onFacebookLoginTap: _loginMethod.loginWithFacebook,
        onCustomProviderTap: _loginMethod.loginWithCustomProvider,
        onWhatsAppLoginTap: _loginMethod.showWhatsAppLoginPopup,
      ),
    );
  }
}
