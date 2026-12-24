// lib/presentations/screens/auth/login_option/data/login_option_data.dart
import 'package:flutter/material.dart';

class LoginOptionCredential {
  final String id;
  final String label;
  final String subtitle;
  final String email;
  final String password;
  final String roleLabel;
  final IconData icon;

  const LoginOptionCredential({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.email,
    required this.password,
    required this.roleLabel,
    required this.icon,
  });
}

abstract final class LoginOptionData {
  static const String hardcodedEmail = 'dani@matrix.com';
  static const String hardcodedPassword = '112233';

  static const List<LoginOptionCredential> presets = [
    LoginOptionCredential(
      id: 'matrix_admin',
      label: 'Matrix Admin (Hardcode)',
      subtitle: 'Akses penuh Monitor, System, Summary & Attendance',
      email: hardcodedEmail,
      password: hardcodedPassword,
      roleLabel: 'matrix_admin',
      icon: Icons.admin_panel_settings_outlined,
    ),
    LoginOptionCredential(
      id: 'field_noc',
      label: 'Teknisi Lapangan / NOC',
      subtitle: 'Isi cepat akun lokal untuk pengujian sesi',
      email: hardcodedEmail,
      password: hardcodedPassword,
      roleLabel: 'matrix_member',
      icon: Icons.engineering_outlined,
    ),
  ];

  static bool verifyCredentials({
    required String email,
    required String password,
  }) {
    return email.trim().toLowerCase() == hardcodedEmail &&
        password == hardcodedPassword;
  }
}
