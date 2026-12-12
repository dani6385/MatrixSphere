import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/navigations/shop_role_guard.dart';

enum _AuthMode { login, register, forgotPassword }

class ShopUserLoginScreen extends StatefulWidget {
  final String usersPath;
  final VoidCallback? onAuthSuccess;

  const ShopUserLoginScreen({
    super.key,
    this.usersPath = 'users',
    this.onAuthSuccess,
  });

  @override
  State<ShopUserLoginScreen> createState() => _ShopUserLoginScreenState();
}

class _ShopUserLoginScreenState extends State<ShopUserLoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final ShopRoleGuard _roleGuard = ShopRoleGuard();

  _AuthMode _authMode = _AuthMode.login;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode newMode) {
    setState(() {
      _authMode = newMode;
      _formKey.currentState?.reset();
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
        return 'Email tidak terdaftar. Silakan periksa kembali atau daftar akun baru.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah digunakan oleh akun lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan oleh administrator.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).';
    }
  }

  /// Menyimpan atau melengkapi data profil pengguna di RTDB (`users/{uid}` dan `shop_sphere/{uid}`)
  Future<void> _syncUserProfileToRtdb(
    User user, {
    String? displayName,
    String? phoneNumber,
    bool isNewUser = false,
  }) async {
    final uid = user.uid;
    final nowIso = DateTime.now().toIso8601String();

    final existingUser = await rtdbService.getMap('${widget.usersPath}/$uid');
    final resolvedName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : (existingUser?['displayName']?.toString().trim().isNotEmpty == true
              ? existingUser!['displayName'].toString().trim()
              : (user.displayName ??
                    user.email?.split('@').first ??
                    'Pengguna'));

    final Map<String, Object?> existingRoles = existingUser?['roles'] is Map
        ? Map<String, Object?>.from(existingUser!['roles'] as Map)
        : <String, Object?>{};

    final userPayload = <String, Object?>{
      'uid': uid,
      'email': user.email ?? '',
      'displayName': resolvedName,
      if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
        'phoneNumber': phoneNumber.trim(),
      'isActive': existingUser?['isActive'] ?? true,
      'hasShopAccount': true,
      'isShopMember': true,
      'role': existingUser?['role'] ?? 'Pembeli',
      'roles': <String, Object?>{
        ...existingRoles,
        'isShopMember': true,
      },
      'updatedAt': nowIso,
      if (isNewUser || existingUser == null) 'createdAt': nowIso,
    };

    await rtdbService.updateData('${widget.usersPath}/$uid', userPayload);

    // Pastikan node shop_sphere/{uid} juga terinisialisasi
    final existingShopNode = await rtdbService.getMap('shop_sphere/$uid');
    if (existingShopNode == null) {
      await rtdbService.updateData('shop_sphere/$uid', <String, Object?>{
        'uid': uid,
        'displayName': resolvedName,
        'email': user.email ?? '',
        'joinedAt': nowIso,
        'status': 'active',
      });
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    await crashlyticsService.log('ShopUserLoginScreen: mencoba login ($email)');
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal mendapatkan sesi pengguna.',
      );
    }

    // Validasi akses menggunakan ShopRoleGuard (cek isActive != false)
    final accessResult = await _roleGuard.evaluateShopAccess(
      signOutOnReject: true,
    );

    if (!accessResult.isAllowed) {
      _showSnackBar(
        accessResult.rejectMessage ?? 'Akses ke Shop Sphere ditolak.',
        isError: true,
      );
      return;
    }

    // Lengkapi node shop_sphere jika user berasal dari modul lain di Matrix Sphere
    if (!accessResult.hasShopAccount) {
      await _syncUserProfileToRtdb(user, isNewUser: false);
    }

    await crashlyticsService.setUserIdentifier(user.uid);
    await crashlyticsService.setCustomKey('app_name', 'shop_sphere');

    if (!mounted) return;
    _showSnackBar('Berhasil masuk ke Shop Sphere!');
    _navigateAfterSuccess();
  }

  Future<void> _handleRegister() async {
    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    await crashlyticsService.log(
      'ShopUserLoginScreen: registrasi akun baru ($email)',
    );

    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal membuat akun pengguna.',
      );
    }

    await user.updateDisplayName(fullName);
    await _syncUserProfileToRtdb(
      user,
      displayName: fullName,
      phoneNumber: phone,
      isNewUser: true,
    );

    await crashlyticsService.setUserIdentifier(user.uid);
    await crashlyticsService.setCustomKey('app_name', 'shop_sphere');

    if (!mounted) return;
    _showSnackBar('Registrasi berhasil! Selamat datang di Shop Sphere.');
    _navigateAfterSuccess();
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();

    await crashlyticsService.log(
      'ShopUserLoginScreen: kirim reset password ($email)',
    );

    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

    if (!mounted) return;
    _showSnackBar(
      'Tautan reset kata sandi telah dikirim ke $email. Periksa kotak masuk atau folder spam.',
    );
    _switchMode(_AuthMode.login);
  }

  void _navigateAfterSuccess() {
    if (widget.onAuthSuccess != null) {
      widget.onAuthSuccess!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      AppNavigation.goToHome(context);
    }
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      switch (_authMode) {
        case _AuthMode.login:
          await _handleLogin();
          break;
        case _AuthMode.register:
          await _handleRegister();
          break;
        case _AuthMode.forgotPassword:
          await _handleForgotPassword();
          break;
      }
    } on FirebaseAuthException catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_user_login_auth_exception_${_authMode.name}',
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_user_login_error_${_authMode.name}',
      );
      await rtdbService.logAppError(
        source: 'ShopUserLoginScreen._submitForm(${_authMode.name})',
        error: e,
        stackTrace: stack,
      );
      _showSnackBar('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String get _headerTitle {
    switch (_authMode) {
      case _AuthMode.login:
        return 'Masuk ke Shop Sphere';
      case _AuthMode.register:
        return 'Buat Akun Baru';
      case _AuthMode.forgotPassword:
        return 'Lupa Kata Sandi';
    }
  }

  String get _headerSubtitle {
    switch (_authMode) {
      case _AuthMode.login:
        return 'Gunakan akun Matrix Sphere atau email terdaftar Anda untuk mulai berbelanja.';
      case _AuthMode.register:
        return 'Daftarkan akun Anda untuk mengakses seluruh ekosistem Matrix Sphere.';
      case _AuthMode.forgotPassword:
        return 'Masukkan email terdaftar Anda untuk menerima tautan pengaturan ulang kata sandi.';
    }
  }

  String get _submitButtonText {
    switch (_authMode) {
      case _AuthMode.login:
        return 'Masuk';
      case _AuthMode.register:
        return 'Daftar Sekarang';
      case _AuthMode.forgotPassword:
        return 'Kirim Tautan Reset';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_headerTitle),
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
                    // Logo / Header Icon
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _authMode == _AuthMode.forgotPassword
                            ? Icons.lock_reset_rounded
                            : (_authMode == _AuthMode.register
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.storefront_rounded),
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _headerTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _headerSubtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Field Nama Lengkap (Hanya mode Registrasi)
                    if (_authMode == _AuthMode.register) ...[
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          hintText: 'Contoh: Budi Santoso',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama lengkap wajib diisi';
                          }
                          if (value.trim().length < 3) {
                            return 'Nama minimal 3 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Field Email (Semua mode)
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: _authMode == _AuthMode.forgotPassword
                          ? TextInputAction.done
                          : TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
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
                        final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                        if (!emailRegex.hasMatch(email)) {
                          return 'Masukkan format email yang valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Field Nomor Telepon / WhatsApp (Opsional pada mode Registrasi)
                    if (_authMode == _AuthMode.register) ...[
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nomor WhatsApp / Telepon (Opsional)',
                          hintText: '081234567890',
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Field Password (Mode Login & Registrasi)
                    if (_authMode != _AuthMode.forgotPassword) ...[
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: _authMode == _AuthMode.register
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (_authMode == _AuthMode.login) _submitForm();
                        },
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Kata sandi wajib diisi';
                          }
                          if (value.length < 6) {
                            return 'Kata sandi minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                    ],

                    // Tombol Lupa Kata Sandi (Hanya mode Login)
                    if (_authMode == _AuthMode.login) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => _switchMode(_AuthMode.forgotPassword),
                          child: const Text('Lupa kata sandi?'),
                        ),
                      ),
                    ],

                    // Field Konfirmasi Password (Hanya mode Registrasi)
                    if (_authMode == _AuthMode.register) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitForm(),
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_reset_outlined),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Konfirmasi kata sandi wajib diisi';
                          }
                          if (value != _passwordController.text) {
                            return 'Konfirmasi kata sandi tidak cocok';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                    ],

                    if (_authMode == _AuthMode.forgotPassword)
                      const SizedBox(height: 24),

                    // Tombol Submit Utama
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitForm,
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
                            : Text(
                                _submitButtonText,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Navigasi antar mode (Login <-> Register <-> Forgot Password)
                    if (_authMode == _AuthMode.login)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Belum punya akun?'),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () => _switchMode(_AuthMode.register),
                            child: const Text(
                              'Daftar Sekarang',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Sudah memiliki akun?'),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () => _switchMode(_AuthMode.login),
                            child: const Text(
                              'Kembali ke Login',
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