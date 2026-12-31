import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/reset_password_appbar.dart';
import 'widgets/reset_password_body.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  bool _isSaving = false;

  Future<void> _submitReset({
    required String currentPassword,
    required String newPassword,
  }) async {
    setState(() => _isSaving = true);
    try {
      // Hubungkan ke MatrixSessionAuth / unifiedService di sini
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Kata sandi berhasil diperbarui',
        isSuccess: true,
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ResetPasswordAppBar(
        onHelp: () {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Tips Keamanan'),
              content: const Text(
                'Gunakan minimal 8 karakter dengan kombinasi huruf besar, angka, dan simbol.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Mengerti'),
                ),
              ],
            ),
          );
        },
      ),
      body: ResetPasswordBody(
        userEmail: 'admin@matrixsphere.local',
        isLoading: _isSaving,
        onSubmit: _submitReset,
      ),
    );
  }
}
