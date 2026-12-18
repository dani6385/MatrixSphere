import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class LoginSreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onAuthSuccess;

  const LoginSreen({
    super.key,
    this.usersPath = 'users',
    this.onAuthSuccess,
  });

  @override
  State<LoginSreen> createState() => _LoginSreenState();
}

class _LoginSreenState extends State<LoginSreen> {
  static const String _appKey = 'matrix_sphere';
  static const String _appTitle = 'Matrix Sphere';

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    UnifiedService.instance.setCurrentRoute('/auth/login');
    unawaited(
      UnifiedService.instance.logScreenView(
        appKey: _appKey,
        appLabel: _appTitle,
        screenName: 'matrix_user_login_screen',
        screenClass: 'LoginSreen',
      ),
    );
    unawaited(
      UnifiedService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.info,
        message: 'LoginSreen dibuka',
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const LoginAppBar(),
      body: LoginBody(
        isLoading: _isLoading,
        onSubmit: (String identifier, String password) {},
      ),
    );
  }
}
