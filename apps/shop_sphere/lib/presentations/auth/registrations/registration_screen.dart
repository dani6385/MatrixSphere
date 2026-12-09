// matrixsphere/apps/shop_sphere/lib/presentations/auth/regitration_screen.dart
import 'package:flutter/material.dart';
import 'package:shop_sphere/presentations/auth/login/shop_login_screen.dart';

class RegistrationPayload {
  final String fullName;
  final String username;
  final String email;
  final String phoneNumber;
  final String password;
  final String sourceMethod;
  final Map<String, dynamic>? extraData;

  const RegistrationPayload({
    required this.fullName,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.password,
    required this.sourceMethod,
    this.extraData,
  });
}

class RegistrationScreen extends StatefulWidget {
  final RegistrationPrefillData? prefill;
  final Future<LoginResult?> Function(RegistrationPayload payload)?
      onRegisterSubmit;
  final void Function(BuildContext context, LoginResult result)?
      onRegistrationSuccess;
  final VoidCallback? onBackToLogin;

  const RegistrationScreen({
    super.key,
    this.prefill,
    this.onRegisterSubmit,
    this.onRegistrationSuccess,
    this.onBackToLogin,
  });

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String _selectedCountryCode = '+62';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeTerms = true;
  bool _isLoading = false;

  static const Color _lilacPrimary = Color(0xFF9B7EF8);
  static const Color _lilacBadgeBg = Color(0xFFF3EEFF);

  @override
  void initState() {
    super.initState();
    final p = widget.prefill;
    _nameController = TextEditingController(text: p?.name ?? '');
    _usernameController = TextEditingController(
      text: (p?.identifier != null && !p!.identifier!.contains('@') && !p.identifier!.startsWith('+'))
          ? p.identifier
          : '',
    );
    _emailController = TextEditingController(
      text: p?.email ??
          ((p?.identifier != null && p!.identifier!.contains('@'))
              ? p.identifier!
              : ''),
    );

    String rawPhone = p?.phone ??
        ((p?.identifier != null && p!.identifier!.startsWith('+'))
            ? p.identifier!
            : '');

    if (rawPhone.startsWith('+62')) {
      _selectedCountryCode = '+62';
      rawPhone = rawPhone.substring(3);
    } else if (rawPhone.startsWith('+60')) {
      _selectedCountryCode = '+60';
      rawPhone = rawPhone.substring(3);
    } else if (rawPhone.startsWith('+65')) {
      _selectedCountryCode = '+65';
      rawPhone = rawPhone.substring(3);
    }
    rawPhone = rawPhone.replaceFirst(RegExp(r'^0+'), '');

    _phoneController = TextEditingController(text: rawPhone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegistration() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_agreeTerms) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Silakan setujui Syarat & Ketentuan terlebih dahulu'),
          ),
        );
      return;
    }

    final cleanPhone =
        _phoneController.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final fullPhone = '$_selectedCountryCode$cleanPhone';
    final method = widget.prefill?.method ?? 'registration';

    final payload = RegistrationPayload(
      fullName: _nameController.text.trim(),
      username: _usernameController.text.trim(),
      email: _emailController.text.trim(),
      phoneNumber: fullPhone,
      password: _passwordController.text,
      sourceMethod: method,
      extraData: widget.prefill?.extraData,
    );

    setState(() => _isLoading = true);

    try {
      final LoginResult? result = widget.onRegisterSubmit != null
          ? await widget.onRegisterSubmit!(payload)
          : LoginResult(
              method: method,
              identifier:
                  payload.email.isNotEmpty ? payload.email : payload.phoneNumber,
              name: payload.fullName,
              email: payload.email,
              phone: payload.phoneNumber,
              isRegistered: true,
            );

      if (!mounted) return;

      final finalResult = result ??
          LoginResult(
            method: method,
            identifier:
                payload.email.isNotEmpty ? payload.email : payload.phoneNumber,
            name: payload.fullName,
            email: payload.email,
            phone: payload.phoneNumber,
            isRegistered: true,
          );

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF2E7D32),
            content: Text('Registrasi berhasil! Akun Anda telah aktif.'),
          ),
        );

      widget.onRegistrationSuccess?.call(context, finalResult);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red.shade700,
            content: Text('Gagal mendaftar: $e'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFBDBDBD)),
      prefixIcon: Icon(prefixIcon, color: _lilacPrimary),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _lilacPrimary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade400),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade600, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefill = widget.prefill;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF222222)),
          onPressed: _isLoading
              ? null
              : (widget.onBackToLogin ?? () => Navigator.of(context).maybePop()),
        ),
        title: const Text(
          'Daftar Akun Baru',
          style: TextStyle(
            color: Color(0xFF222222),
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 64,
                          width: 64,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: _lilacBadgeBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 32,
                            color: _lilacPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Lengkapi Data Akun',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF222222),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          prefill?.identifier != null &&
                                  prefill!.identifier!.isNotEmpty
                              ? 'Akun untuk "${prefill.identifier}" belum terdaftar. Silakan buat akun baru.'
                              : 'Buat akun baru untuk mulai menggunakan aplikasi',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF6E6E6E),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Nama Lengkap
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading,
                          decoration: _fieldDecoration(
                            label: 'Nama Lengkap',
                            hint: 'Masukkan nama lengkap',
                            prefixIcon: Icons.badge_outlined,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama lengkap wajib diisi';
                            }
                            if (value.trim().length < 2) {
                              return 'Nama minimal 2 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Username
                        TextFormField(
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading,
                          decoration: _fieldDecoration(
                            label: 'Username',
                            hint: 'contoh: toko_dani',
                            prefixIcon: Icons.alternate_email_rounded,
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Username wajib diisi';
                            }
                            if (!RegExp(r'^[a-zA-Z0-9._-]{3,24}$')
                                .hasMatch(text)) {
                              return 'Username 3-24 karakter (huruf, angka, ., _, -)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Email
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading,
                          decoration: _fieldDecoration(
                            label: 'Email',
                            hint: 'nama@email.com',
                            prefixIcon: Icons.email_outlined,
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Email wajib diisi';
                            }
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(text)) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Nomor HP
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading,
                          decoration: InputDecoration(
                            labelText: 'Nomor HP',
                            hintText: '81313795676',
                            hintStyle: const TextStyle(color: Color(0xFFBDBDBD)),
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(left: 14, right: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedCountryCode,
                                      style: const TextStyle(
                                        color: Color(0xFF4A3678),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                            value: '+62', child: Text('+62')),
                                        DropdownMenuItem(
                                            value: '+60', child: Text('+60')),
                                        DropdownMenuItem(
                                            value: '+65', child: Text('+65')),
                                      ],
                                      onChanged: _isLoading
                                          ? null
                                          : (val) {
                                              if (val != null) {
                                                setState(() =>
                                                    _selectedCountryCode = val);
                                              }
                                            },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: _lilacPrimary,
                                width: 1.6,
                              ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Nomor HP wajib diisi';
                            }
                            if (!RegExp(r'^[0-9]{8,13}$').hasMatch(text)) {
                              return 'Format nomor HP tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Password
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading,
                          decoration: _fieldDecoration(
                            label: 'Password',
                            hint: 'Minimal 6 karakter',
                            prefixIcon: Icons.lock_outline_rounded,
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password wajib diisi';
                            }
                            if (value.length < 6) {
                              return 'Password minimal 6 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Konfirmasi Password
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          textInputAction: TextInputAction.done,
                          enabled: !_isLoading,
                          onFieldSubmitted: (_) => _submitRegistration(),
                          decoration: _fieldDecoration(
                            label: 'Konfirmasi Password',
                            hint: 'Ulangi password',
                            prefixIcon: Icons.lock_reset_rounded,
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscureConfirmPassword =
                                    !_obscureConfirmPassword,
                              ),
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Konfirmasi password wajib diisi';
                            }
                            if (value != _passwordController.text) {
                              return 'Password tidak cocok';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),

                        // Checkbox Persetujuan
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: _agreeTerms,
                              activeColor: _lilacPrimary,
                              onChanged: _isLoading
                                  ? null
                                  : (val) => setState(
                                        () => _agreeTerms = val ?? false,
                                      ),
                            ),
                            const Expanded(
                              child: Text(
                                'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF6E6E6E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Tombol Daftar
                        SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: _isLoading ? null : _submitRegistration,
                            icon: const Icon(Icons.how_to_reg_rounded, size: 20),
                            label: const Text(
                              'Daftar Sekarang',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: _lilacPrimary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Kembali ke Login
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Sudah punya akun? ',
                              style: TextStyle(
                                color: Color(0xFF6E6E6E),
                                fontSize: 13.5,
                              ),
                            ),
                            GestureDetector(
                              onTap: _isLoading
                                  ? null
                                  : (widget.onBackToLogin ??
                                      () => Navigator.of(context).maybePop()),
                              child: const Text(
                                'Masuk di sini',
                                style: TextStyle(
                                  color: _lilacPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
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

            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.15),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}