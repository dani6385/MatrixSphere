import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class LoginCredentialPreset {
  final String id;
  final String label;
  final String email;
  final String password;
  final String roleLabel;
  final IconData icon;

  const LoginCredentialPreset({
    required this.id,
    required this.label,
    required this.email,
    required this.password,
    required this.roleLabel,
    required this.icon,
  });
}

class LoginAppConfig {
  final String title;
  final String shortLabel;
  final String subtitle;
  final List<String> accountNotes;
  final String forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? shopRegisterRoute;
  final bool showLoginMethods;
  final bool enableForgotPassword;
  final bool enableLogin;

  const LoginAppConfig({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
    required this.accountNotes,
    this.forgotPasswordRoute = '/reset-password',
    this.userRegisterRoute,
    this.shopRegisterRoute,
    this.showLoginMethods = true,
    this.enableForgotPassword = true,
    this.enableLogin = true,
  });
}

class LoginData {
  LoginData._();

  static const String hardcodedEmail = 'dani@matrix.com';
  static const String hardcodedPassword = '112233';

  static const List<LoginCredentialPreset> presets = [
    LoginCredentialPreset(
      id: 'matrix_admin',
      label: 'Admin Utama Matrix',
      email: hardcodedEmail,
      password: hardcodedPassword,
      roleLabel: 'Hardcoded / Dev',
      icon: Icons.admin_panel_settings_outlined,
    ),
  ];

  static bool verifyCredentials({
    required String email,
    required String password,
  }) {
    return email.trim().toLowerCase() == hardcodedEmail.toLowerCase() &&
        password == hardcodedPassword;
  }

  static LoginAppConfig configFor(MatrixAppSource appSource) {
    switch (appSource) {
      case MatrixAppSource.shopSphere:
        return const LoginAppConfig(
          title: 'Login Shop Sphere',
          shortLabel: 'Shop Sphere',
          subtitle: 'Masuk untuk mengakses dashboard Shop Sphere',
          accountNotes: [
            'Akun Terdaftar Shop Sphere:',
            '• Gunakan email pembeli aktif di Firebase Auth',
            '• Belum punya akun? Gunakan menu Daftar Akun',
          ],
          userRegisterRoute: '/user-registration',
        );
      case MatrixAppSource.sellerSphere:
        return const LoginAppConfig(
          title: 'Login Seller Sphere',
          shortLabel: 'Seller Sphere',
          subtitle: 'Masuk untuk mengakses dashboard Seller Sphere',
          accountNotes: [
            'Akun Terdaftar Seller Sphere:',
            '• Gunakan akun pemilik/pengelola toko aktif',
            '• Pendaftaran toko baru melalui menu Daftar Toko',
          ],
          shopRegisterRoute: '/shop-registration',
        );
      case MatrixAppSource.adminMikrotik:
        return const LoginAppConfig(
          title: 'Login Admin Mikrotik',
          shortLabel: 'Admin Mikrotik',
          subtitle: 'Masuk untuk mengakses dashboard Admin Mikrotik',
          accountNotes: [
            'Akun Terdaftar Admin Mikrotik:',
            '• Khusus operator jaringan terotorisasi',
            '• Pastikan hak akses aplikasi telah aktif',
          ],
          enableForgotPassword: false,
        );
      case MatrixAppSource.clientConnect:
        return const LoginAppConfig(
          title: 'Login Client Connect',
          shortLabel: 'Client Connect',
          subtitle: 'Masuk untuk mengakses dashboard Client Connect',
          accountNotes: [
            'Akun Terdaftar Client Connect:',
            '• Gunakan kredensial klien yang sudah diaktifkan',
            '• Pastikan hak akses aplikasi telah aktif',
          ],
          enableForgotPassword: false,
        );
      case MatrixAppSource.matrixSphere:
        return const LoginAppConfig(
          title: 'Login MatrixSphere',
          shortLabel: 'MatrixSphere',
          subtitle: 'Masuk untuk mengakses dashboard MatrixSphere',
          accountNotes: [
            'Akun Terdaftar MatrixSphere:',
            '• Gunakan kredensial aktif di Firebase Auth',
            '• Pastikan hak akses aplikasi telah aktif',
          ],
        );
    }
  }
}
