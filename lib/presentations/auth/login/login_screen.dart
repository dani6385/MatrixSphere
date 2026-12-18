import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class HardcodedUser {
  final String uid;
  final String username;
  final String email;
  final String password;
  final String role;

  const HardcodedUser({
    required this.uid,
    required this.username,
    required this.email,
    required this.password,
    required this.role,
  });
}

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const LoginScreen({super.key, this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const List<HardcodedUser> _hardcodedUsers = [
    HardcodedUser(
      uid: 'usr_admin_001',
      username: 'admin',
      email: 'admin@matrixsphere.local',
      password: 'Admin123!',
      role: 'Admin',
    ),
    HardcodedUser(
      uid: 'usr_staff_002',
      username: 'dani',
      email: 'dani@matrixsphere.local',
      password: 'Dani123!',
      role: 'Staff',
    ),
  ];

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handleLogin(String identifier, String password) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 350));

    final normalizedId = identifier.trim().toLowerCase();
    HardcodedUser? matchedUser;
    for (final user in _hardcodedUsers) {
      final matchesEmail = user.email.toLowerCase() == normalizedId;
      final matchesUsername = user.username.toLowerCase() == normalizedId;
      if ((matchesEmail || matchesUsername) && user.password == password) {
        matchedUser = user;
        break;
      }
    }

    if (!mounted) return;

    if (matchedUser == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Email/username atau password tidak sesuai.';
      });

      unawaited(
        telemetryService.recordLog(
          app: MatrixAppSource.matrixSphere,
          level: TelemetryLogLevel.warning,
          message: 'Percobaan login gagal untuk: $identifier',
        ),
      );
      return;
    }

    await telemetryService.bindUser(
      matchedUser.uid,
      app: MatrixAppSource.matrixSphere,
    );
    await telemetryService.setUserContext(
      appKey: MatrixAppSource.matrixSphere.key,
      appLabel: MatrixAppSource.matrixSphere.label,
      uid: matchedUser.uid,
      role: matchedUser.role,
    );
    await telemetryService.logEvent(
      appKey: MatrixAppSource.matrixSphere.key,
      appLabel: MatrixAppSource.matrixSphere.label,
      eventName: 'login_success',
      params: <String, Object?>{
        'auth_mode': 'hardcoded',
        'role': matchedUser.role,
      },
    );
    if (!mounted) return;
    AppNavigation.goToHome(context);
    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
    } else {
      AppNavigation.goToHome(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LoginAppBar(
        title: 'Login MatrixSphere',
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: LoginBody(
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        demoHintText:
            'Akun Hardcode:\n• admin / admin@matrixsphere.local (Pass: Admin123!)\n• dani / dani@matrixsphere.local (Pass: Dani123!)',
        onSubmit: _handleLogin,
      ),
    );
  }
}
