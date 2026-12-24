import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'data/login_option_data.dart';
import 'widgets/login_option_appbar.dart';
import 'widgets/login_option_body.dart';

class LoginOptionScreen extends StatefulWidget {
  final VoidCallback? onSuccess;
  final MatrixAppSource appSource;

  const LoginOptionScreen({
    super.key,
    this.onSuccess,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<LoginOptionScreen> createState() => _LoginOptionScreenState();
}

class _LoginOptionScreenState extends State<LoginOptionScreen> {
  final _emailCtrl = TextEditingController(
    text: LoginOptionData.hardcodedEmail,
  );
  final _passCtrl = TextEditingController(
    text: LoginOptionData.hardcodedPassword,
  );
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final email = _emailCtrl.text.trim();
    final valid = LoginOptionData.verifyCredentials(
      email: email,
      password: _passCtrl.text,
    );

    setState(() {
      _isLoading = false;
      _error = valid ? null : 'Email atau password hardcoded tidak sesuai.';
    });

    if (!valid) {
      unawaited(
        unifiedServices().logError(
          widget.appSource,
          'Login hardcoded gagal',
          extra: <String, dynamic>{
            'email': email,
            'screen': 'LoginOptionScreen',
          },
          message: '',
          error: 'error',
        ),
      );
      return;
    }

    unawaited(unifiedServices().bindUser(email, app: widget.appSource));

    widget.onSuccess?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LoginOptionAppBar(
        onQuickFill: () {
          _emailCtrl.text = LoginOptionData.hardcodedEmail;
          _passCtrl.text = LoginOptionData.hardcodedPassword;
          setState(() => _error = null);
        },
      ),
      body: LoginOptionBody(
        emailController: _emailCtrl,
        passwordController: _passCtrl,
        isLoading: _isLoading,
        errorMessage: _error,
        onSelectPreset: (preset) {
          _emailCtrl.text = preset.email;
          _passCtrl.text = preset.password;
          setState(() => _error = null);
        },
        onSubmit: _submit,
      ),
    );
  }
}
