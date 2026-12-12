import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/navigations/app_router.dart';


import 'widgets/shop_login_body.dart';
import 'widgets/shop_login_metod.dart';

class ShopLoginScreen extends StatefulWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onLogoutSuccess;
  final void Function(BuildContext context, UserCredential? credential)?
      onLoginSuccess;

  const ShopLoginScreen({
    super.key,
    this.onOpenLogin,
    this.onLogoutSuccess,
    this.onLoginSuccess,
  });

  @override
  State<ShopLoginScreen> createState() => _ShopLoginScreenState();
}

class _ShopLoginScreenState extends State<ShopLoginScreen> {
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
      _checkAndShowRejectMessage();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowRejectMessage();
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _checkAndShowRejectMessage() {
    if (!mounted) return;
    final rejectMsg = consumeShopRejectMessage();
    if (rejectMsg != null && rejectMsg.isNotEmpty) {
      if (_isLoading) {
        setState(() => _isLoading = false);
      }
      _showMessage(rejectMsg, isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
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
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Login Firebase berhasil pada ShopLoginScreen (menunggu guard)',
        extra: {
          'uid': user.uid,
          'provider': user.providerData.isNotEmpty
              ? user.providerData.first.providerId
              : 'unknown',
        },
      ),
    );
    unawaited(crashlyticsService.setUserIdentifier(user.uid));
    unawaited(crashlyticsService.setCustomKey('app_name', 'shop_sphere'));
    unawaited(
      crashlyticsService.log(
        'ShopLoginScreen: auth sukses (${user.uid}), evaluasi ShopRoleGuard...',
      ),
    );

    // Biarkan appRouter + ShopRoleGuard yang mengarahkan ke Home atau Lengkapi Profil.
    widget.onLoginSuccess?.call(context, credential);
  }

  ShopLoginMethod get _loginMethod => ShopLoginMethod(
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
      body: ShopLoginBody(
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
