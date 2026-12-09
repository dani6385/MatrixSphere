// presentations/auth/login/login_screen.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/login_models.dart';
import 'widgets/app_bar.dart';
import 'widgets/app_body.dart';

class ShopLoginScreen extends StatelessWidget {
  final void Function(BuildContext context, LoginResult result)? onLoginSuccess;
  final void Function(BuildContext context, RegistrationPrefillData prefill)?
      onNavigateToRegister;

  const ShopLoginScreen({
    super.key,
    this.onLoginSuccess,
    this.onNavigateToRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: buildShopLoginAppBar(context),
      body: ShopLoginBody(
        onLoginSuccess: onLoginSuccess,
        onNavigateToRegister: onNavigateToRegister,
      ),
    );
  }
}