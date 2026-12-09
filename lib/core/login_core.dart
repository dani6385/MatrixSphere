import 'package:flutter/material.dart';
import '../config/login_config.dart';

class LoginScope extends InheritedWidget {
  final LoginConfig config;

  const LoginScope({
    super.key,
    required this.config,
    required super.child,
  });

  static LoginConfig of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LoginScope>();
    assert(scope != null, 'LoginScope tidak ditemukan di tree widget.');
    return scope!.config;
  }

  @override
  bool updateShouldNotify(LoginScope oldWidget) => config != oldWidget.config;
}