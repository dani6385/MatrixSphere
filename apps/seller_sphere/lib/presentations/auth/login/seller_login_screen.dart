// matrixsphare/apps/seller_sphere/lib/logic/controllers/login_controler.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/logic/controllers/login_controller.dart';
import 'package:matrix_sphere/models/login_auth_method.dart';
import 'package:matrix_sphere/presentations/auth/login/login_appbar.dart';
import 'login_body.dart';

class SellerLoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final Future<User?> Function(String identifier, String password)?
  onEmailPasswordLogin;
  final Future<User?> Function()? onGoogleLogin;
  final Future<User?> Function()? onFacebookLogin;
  final Future<User?> Function()? onInstagramLogin;
  final Future<User?> Function()? onWhatsAppLogin;
  final LoginController? controller;

  const SellerLoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.onEmailPasswordLogin,
    this.onGoogleLogin,
    this.onFacebookLogin,
    this.onInstagramLogin,
    this.onWhatsAppLogin,
    this.controller,
  });

  @override
  State<SellerLoginScreen> createState() => _SellerLoginScreenState();
}

class _SellerLoginScreenState extends State<SellerLoginScreen> {
  late final LoginController _controller;
  late final bool _ownsController;

  bool get isLoadingPhone => false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? LoginController();
    _controller.init();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: const LoginAppBar(),
          body: SellerLoginBody(
            controller: _controller,
            onSubmitEmailPassword: () => _controller.submitEmailPassword(
              onSuccess: widget.onLoginSuccess,
              onError: _showError,
              customHandler: widget.onEmailPasswordLogin,
            ),
            onSubmitGoogle: () => _controller.submitGoogle(
              onSuccess: widget.onLoginSuccess,
              onError: _showError,
              customHandler: widget.onGoogleLogin,
            ),
            isBusy: _controller.isBusy,
            isLoadingGoogle: _controller.activeMethod == LoginAuthMethod.google,
            isLoadingFacebook: false,
            isLoadingInstagram: false,
            isLoadingWhatsapp: false,
            isLoadingTiktok: false,
            isLoadingPhone: isLoadingPhone,
            onSubmiFacebook: () => _controller.submitfacebook(
              onSuccess: widget.onLoginSuccess,
              onError: _showError,
              customHandler: widget.onFacebookLogin,
            ),
            onSubmiInstagram: () {},
            onSubmiWhatsapp: () {},
            onSubmiTiktok: () {},
            onSubmiPhone: () {},
          ),
        );
      },
    );
  }
}
