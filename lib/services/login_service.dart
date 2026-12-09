import 'package:flutter/material.dart';
import '../data/login_data.dart';
import '../config/login_config.dart';
import '../models/login_models.dart';
import '../utils/login_utils.dart';

class LoginService {
  final LoginData _data;

  LoginService({LoginData? data}) : _data = data ?? LoginData();

  Future<void> executeAuth({
    required BuildContext context,
    required LoginConfig config,
    required String method,
    required Future<LoginResult?> Function()? action,
    required ValueChanged<bool> setLoading,
    String? fallbackIdentifier,
    String? fallbackPhone,
    String? fallbackEmail,
  }) async {
    if (action == null) return;
    setLoading(true);

    try {
      final result = await action();
      if (!context.mounted) return;

      final finalResult =
          result ??
          LoginResult(
            method: method,
            identifier: fallbackIdentifier,
            phone: fallbackPhone,
            email: fallbackEmail,
          );

      if (!finalResult.isRegistered) {
        LoginUtils.showSnackBar(
          context,
          'Akun belum terdaftar, mengalihkan ke halaman registrasi...',
          backgroundColor: const Color(0xFF6A4FB8),
        );
        config.onNavigateToRegister?.call(
          RegistrationPrefillData(
            method: finalResult.method,
            identifier: finalResult.identifier ?? fallbackIdentifier,
            name: finalResult.name,
            email: finalResult.email ?? fallbackEmail,
            phone: finalResult.phone ?? fallbackPhone,
            extraData: finalResult.payload,
          ),
        );
        return;
      }

      LoginUtils.showSnackBar(
        context,
        finalResult.identifier != null && finalResult.identifier!.isNotEmpty
            ? 'Login berhasil (${finalResult.identifier})'
            : 'Login via ${finalResult.method} berhasil',
        backgroundColor: const Color(0xFF2E7D32),
      );
      config.onLoginSuccess?.call(finalResult);
    } on AccountNotRegisteredException catch (e) {
      if (!context.mounted) return;
      LoginUtils.showSnackBar(
        context,
        'Akun belum terdaftar, mengalihkan ke halaman registrasi...',
        backgroundColor: const Color(0xFF6A4FB8),
      );
      config.onNavigateToRegister?.call(
        RegistrationPrefillData(
          method: e.method ?? method,
          identifier: e.identifier ?? fallbackIdentifier,
          name: e.name,
          email: e.email ?? fallbackEmail,
          phone: e.phone ?? fallbackPhone,
          extraData: e.extraData,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      LoginUtils.showSnackBar(
        context,
        'Gagal login: $e',
        backgroundColor: Colors.red.shade700,
      );
    } finally {
      setLoading(false);
    }
  }

  Future<LoginResult?> resolveCredentials(
    LoginConfig config,
    String userOrEmail,
    String password,
  ) {
    final handler =
        config.onCredentialsLogin ??
        (user, pass) => _data.signInWithCredentials(user, pass);
    return handler(userOrEmail, password);
  }
}
