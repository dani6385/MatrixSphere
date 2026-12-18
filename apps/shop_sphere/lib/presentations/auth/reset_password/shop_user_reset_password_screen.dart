import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class ShopUserResetPasswordScreen extends StatefulWidget {
  final String? initialEmail;
  final VoidCallback? onResetSent;
  final VoidCallback? onBackToLogin;

  const ShopUserResetPasswordScreen({
    super.key,
    this.initialEmail,
    this.onResetSent,
    this.onBackToLogin,
  });

  @override
  State<ShopUserResetPasswordScreen> createState() =>
      _ShopUserResetPasswordScreenState();
}

class _ShopUserResetPasswordScreenState
    extends State<ShopUserResetPasswordScreen> {

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  bool _isLoading = false;
  bool _isEmailSent = false;
  String _sentToEmail = '';

  Timer? _resendTimer;
  int _resendCooldownSeconds = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  void _startCooldown([int seconds = 60]) {
    _resendTimer?.cancel();
    setState(() => _resendCooldownSeconds = seconds);

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _resendCooldownSeconds = 0);
      } else {
        setState(() => _resendCooldownSeconds--);
      }
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Email tidak terdaftar. Silakan periksa kembali alamat email Anda.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan oleh administrator.';
      case 'too-many-requests':
        return 'Terlalu banyak permintaan reset kata sandi. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return e.message ??
            'Terjadi kesalahan saat mengirim tautan reset (${e.code}).';
    }
  }


  Future<void> _sendResetEmail() async {
    if (_isLoading || _resendCooldownSeconds > 0) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    try {
      

      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    

      if (!mounted) return;
      setState(() {
        _isEmailSent = true;
        _sentToEmail = email;
      });
      _startCooldown(60);
      _showSnackBar(
        'Tautan reset kata sandi telah dikirim ke $email.',
      );
      widget.onResetSent?.call();
    } on FirebaseAuthException catch (e) {
      
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e) {
      
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleBackToLogin() {
    if (widget.onBackToLogin != null) {
      widget.onBackToLogin!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    } else {
      AppNavigation.pushToLogin(context);
    }
  }

  void _resetToFormInput() {
    setState(() {
      _isEmailSent = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lupa Kata Sandi'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _isEmailSent
                            ? Colors.green.withValues(alpha: 0.14)
                            : colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isEmailSent
                            ? Icons.mark_email_read_outlined
                            : Icons.lock_reset_rounded,
                        size: 36,
                        color: _isEmailSent
                            ? Colors.green.shade700
                            : colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _isEmailSent ? 'Periksa Email Anda' : 'Lupa Kata Sandi',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isEmailSent
                          ? 'Kami telah mengirimkan tautan pengaturan ulang kata sandi ke:\n$_sentToEmail'
                          : 'Masukkan alamat email yang terdaftar pada akun Shop Sphere Anda untuk menerima tautan pengaturan ulang kata sandi.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 28),

                    if (!_isEmailSent) ...[
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.email],
                        onFieldSubmitted: (_) => _sendResetEmail(),
                        decoration: const InputDecoration(
                          labelText: 'Alamat Email',
                          hintText: 'nama@email.com',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (email.isEmpty) {
                            return 'Email wajib diisi';
                          }
                          final emailRegex = RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          );
                          if (!emailRegex.hasMatch(email)) {
                            return 'Masukkan format email yang valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _sendResetEmail,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text(
                                  'Kirim Tautan Reset',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Jika email tidak muncul di kotak masuk dalam beberapa menit, silakan periksa folder Spam atau Promosi.',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _handleBackToLogin,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Kembali ke Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: (_isLoading || _resendCooldownSeconds > 0)
                            ? null
                            : _sendResetEmail,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          _resendCooldownSeconds > 0
                              ? 'Kirim Ulang dalam ${_resendCooldownSeconds}d'
                              : 'Kirim Ulang Tautan',
                        ),
                      ),
                      TextButton(
                        onPressed: _isLoading ? null : _resetToFormInput,
                        child: const Text('Gunakan Alamat Email Lain'),
                      ),
                    ],

                    const SizedBox(height: 20),

                    if (!_isEmailSent)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Ingat kata sandi Anda?'),
                          TextButton(
                            onPressed: _isLoading ? null : _handleBackToLogin,
                            child: const Text(
                              'Masuk di Sini',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}