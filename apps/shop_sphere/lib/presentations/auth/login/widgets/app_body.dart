// presentations/auth/login/widgets/app_body.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/config/login_config.dart';
import 'package:matrix_sphere/core/login_core.dart';
import 'package:matrix_sphere/models/login_models.dart';
import 'package:matrix_sphere/ui/login_ui.dart';


class ShopLoginBody extends StatelessWidget {
  final void Function(BuildContext context, LoginResult result)? onLoginSuccess;
  final void Function(BuildContext context, RegistrationPrefillData prefill)?
      onNavigateToRegister;

  const ShopLoginBody({
    super.key,
    this.onLoginSuccess,
    this.onNavigateToRegister,
  });

  @override
  Widget build(BuildContext context) {
    return LoginScope(
      config: LoginConfig(
        appName: 'Shop_sphere',
        title: 'Shop Sphere',
        subtitle: 'Masuk untuk mengelola toko dan pesanan Anda',
        headerIcon: Icons.store_mall_directory_rounded,
        onLoginSuccess: (res) => onLoginSuccess?.call(context, res),
        onNavigateToRegister: (prefill) =>
            onNavigateToRegister?.call(context, prefill),
      ),
      child: const LoginBody(),
    );
  }
}