import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/login_option_appbar.dart';
import 'widgets/login_option_body.dart';

class LoginOptionScreen extends StatelessWidget {
  const LoginOptionScreen({super.key});

  void _handleOption(BuildContext context, LoginOptionType option) {
    switch (option) {
      case LoginOptionType.emailPassword:
        context.push('/login');
      case LoginOptionType.otp:
        context.push('/verification');
      case LoginOptionType.biometric:
        // Panggil autentikasi biometrik / MatrixSessionAuth
        break;
      case LoginOptionType.sso:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LoginOptionAppBar(
        onHelp: () {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Bantuan Masuk'),
              content: const Text(
                'Jika mengalami kendala saat masuk, gunakan metode OTP atau menu Reset Password.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        },
      ),
      body: LoginOptionBody(
        appName: 'MatrixSphere',
        activeSessionHint: 'Dilindungi oleh MatrixSessionAuth',
        showBiometric: true,
        isBiometricAvailable: true,
        onSelectOption: (option) => _handleOption(context, option),
        onForgotPassword: () => context.push('/reset-password'),
      ),
    );
  }
}
