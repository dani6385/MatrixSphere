import 'dart:async';

import 'package:flutter/material.dart';

enum ResetPasswordMode { currentPassword, forgotEmail, forgotOtp }

class ResetPasswordBody extends StatefulWidget {
  final String? userEmail;
  final bool isLoading;
  final bool requireCurrentPassword;
  final ResetPasswordMode initialMode;
  final Future<void> Function({
    required String currentPassword,
    required String newPassword,
  })?
  onSubmit;
  final Future<void> Function(String email)? onSendEmailReset;
  final Future<void> Function(String target)? onSendOtp;
  final Future<void> Function({
    required String target,
    required String otpCode,
    required String newPassword,
  })?
  onVerifyOtpAndReset;

  const ResetPasswordBody({
    super.key,
    this.userEmail,
    this.isLoading = false,
    this.requireCurrentPassword = true,
    this.initialMode = ResetPasswordMode.currentPassword,
    this.onSubmit,
    this.onSendEmailReset,
    this.onSendOtp,
    this.onVerifyOtpAndReset,
  });

  @override
  State<ResetPasswordBody> createState() => _ResetPasswordBodyState();
}

class _ResetPasswordBodyState extends State<ResetPasswordBody> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  late ResetPasswordMode _mode;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _otpSent = false;
  bool _emailSent = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  double _passwordStrength = 0.0;
  String _strengthLabel = 'Belum diisi';

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    if (widget.userEmail != null && widget.userEmail!.isNotEmpty) {
      _emailController.text = widget.userEmail!;
    }
    _newController.addListener(_evaluatePasswordStrength);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _newController.removeListener(_evaluatePasswordStrength);
    _currentController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startResendCooldown([int seconds = 60]) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  void _switchMode(ResetPasswordMode mode) {
    if (widget.isLoading || _mode == mode) return;
    setState(() {
      _mode = mode;
      _otpSent = false;
      _emailSent = false;
    });
    _formKey.currentState?.reset();
  }

  void _evaluatePasswordStrength() {
    final value = _newController.text;
    double score = 0;

    if (value.isEmpty) {
      setState(() {
        _passwordStrength = 0;
        _strengthLabel = 'Belum diisi';
      });
      return;
    }

    if (value.length >= 8) score += 0.3;
    if (value.length >= 12) score += 0.15;
    if (RegExp(r'[A-Z]').hasMatch(value)) score += 0.2;
    if (RegExp(r'[0-9]').hasMatch(value)) score += 0.15;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) score += 0.2;

    final clamped = score.clamp(0.0, 1.0);
    String label = 'Lemah';
    if (clamped >= 0.8) {
      label = 'Sangat Kuat';
    } else if (clamped >= 0.55) {
      label = 'Cukup Kuat';
    }

    setState(() {
      _passwordStrength = clamped;
      _strengthLabel = label;
    });
  }

  Color _strengthColor(ThemeData theme) {
    if (_passwordStrength >= 0.8) return Colors.green;
    if (_passwordStrength >= 0.55) return Colors.orange;
    if (_passwordStrength > 0) return Colors.red;
    return theme.dividerColor;
  }

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email atau kontak wajib diisi';
    if (_mode == ResetPasswordMode.forgotEmail) {
      final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
      if (!emailRegex.hasMatch(text)) return 'Format email tidak valid';
    }
    return null;
  }

  Future<void> _handleSendEmailReset() async {
    if (widget.isLoading) return;
    final email = _emailController.text.trim();
    if (_validateEmail(email) != null) {
      _formKey.currentState?.validate();
      return;
    }
    await widget.onSendEmailReset?.call(email);
    if (!mounted) return;
    setState(() => _emailSent = true);
    _startResendCooldown();
  }

  Future<void> _handleSendOtp() async {
    if (widget.isLoading || _resendSeconds > 0) return;
    final target = _emailController.text.trim();
    if (target.isEmpty) {
      _formKey.currentState?.validate();
      return;
    }
    await widget.onSendOtp?.call(target);
    if (!mounted) return;
    setState(() => _otpSent = true);
    _startResendCooldown();
  }

  Future<void> _handlePrimaryAction() async {
    if (widget.isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    switch (_mode) {
      case ResetPasswordMode.currentPassword:
        await widget.onSubmit?.call(
          currentPassword: _currentController.text.trim(),
          newPassword: _newController.text.trim(),
        );
      case ResetPasswordMode.forgotEmail:
        await _handleSendEmailReset();
      case ResetPasswordMode.forgotOtp:
        await widget.onVerifyOtpAndReset?.call(
          target: _emailController.text.trim(),
          otpCode: _otpController.text.trim(),
          newPassword: _newController.text.trim(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strengthColor = _strengthColor(theme);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeaderBanner(theme),
            const SizedBox(height: 14),
            _buildModeSelector(),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_mode == ResetPasswordMode.currentPassword)
                      ..._buildCurrentPasswordFields(theme, strengthColor),
                    if (_mode == ResetPasswordMode.forgotEmail)
                      ..._buildForgotEmailFields(theme),
                    if (_mode == ResetPasswordMode.forgotOtp)
                      ..._buildForgotOtpFields(theme, strengthColor),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildSubmitButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(ThemeData theme) {
    final (title, subtitle, icon) = switch (_mode) {
      ResetPasswordMode.currentPassword => (
        'Perbarui Kata Sandi',
        widget.userEmail != null
            ? 'Akun: ${widget.userEmail}'
            : 'Verifikasi sandi lama lalu tetapkan sandi baru.',
        Icons.lock_reset,
      ),
      ResetPasswordMode.forgotEmail => (
        'Lupa Sandi via Email',
        'Kirim tautan atau kode pemulihan ke email terdaftar.',
        Icons.mark_email_read_outlined,
      ),
      ResetPasswordMode.forgotOtp => (
        'Verifikasi Kode OTP',
        'Masukkan email/nomor terdaftar, kode OTP 6 digit, dan sandi baru.',
        Icons.phonelink_lock_outlined,
      ),
    };

    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32, color: theme.colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    return SegmentedButton<ResetPasswordMode>(
      segments: const [
        ButtonSegment(
          value: ResetPasswordMode.currentPassword,
          label: Text('Sandi Lama'),
          icon: Icon(Icons.password, size: 18),
        ),
        ButtonSegment(
          value: ResetPasswordMode.forgotEmail,
          label: Text('Email'),
          icon: Icon(Icons.email_outlined, size: 18),
        ),
        ButtonSegment(
          value: ResetPasswordMode.forgotOtp,
          label: Text('OTP'),
          icon: Icon(Icons.sms_outlined, size: 18),
        ),
      ],
      selected: {_mode},
      onSelectionChanged: (selection) => _switchMode(selection.first),
    );
  }

  List<Widget> _buildCurrentPasswordFields(
    ThemeData theme,
    Color strengthColor,
  ) {
    return [
      if (widget.requireCurrentPassword) ...[
        TextFormField(
          controller: _currentController,
          obscureText: _obscureCurrent,
          enabled: !widget.isLoading,
          decoration: InputDecoration(
            labelText: 'Kata Sandi Saat Ini',
            prefixIcon: const Icon(Icons.lock_outline),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureCurrent
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () =>
                  setState(() => _obscureCurrent = !_obscureCurrent),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Kata sandi saat ini wajib diisi';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
      ],
      ..._buildNewPasswordSection(theme, strengthColor),
    ];
  }

  List<Widget> _buildForgotEmailFields(ThemeData theme) {
    return [
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        enabled: !widget.isLoading,
        decoration: InputDecoration(
          labelText: 'Email Terdaftar',
          hintText: 'admin@matrixsphere.local',
          prefixIcon: const Icon(Icons.email_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: _validateEmail,
      ),
      if (_emailSent) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tautan reset telah dikirim ke ${_emailController.text.trim()}. Periksa inbox atau folder spam.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
      if (_resendSeconds > 0) ...[
        const SizedBox(height: 10),
        Text(
          'Kirim ulang tersedia dalam $_resendSeconds detik',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    ];
  }

  List<Widget> _buildForgotOtpFields(ThemeData theme, Color strengthColor) {
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextFormField(
              controller: _emailController,
              enabled: !widget.isLoading,
              decoration: InputDecoration(
                labelText: 'Email atau No. HP',
                prefixIcon: const Icon(Icons.contact_mail_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Wajib diisi';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 56,
            child: OutlinedButton(
              onPressed: (widget.isLoading || _resendSeconds > 0)
                  ? null
                  : _handleSendOtp,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _resendSeconds > 0
                    ? '${_resendSeconds}s'
                    : (_otpSent ? 'Kirim Ulang' : 'Kirim OTP'),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _otpController,
        keyboardType: TextInputType.number,
        maxLength: 6,
        enabled: !widget.isLoading,
        decoration: InputDecoration(
          labelText: 'Kode OTP (6 Digit)',
          counterText: '',
          prefixIcon: const Icon(Icons.pin_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (value) {
          final code = value?.trim() ?? '';
          if (code.length != 6 || !RegExp(r'^\d{6}$').hasMatch(code)) {
            return 'Masukkan 6 digit kode OTP';
          }
          return null;
        },
      ),
      const SizedBox(height: 16),
      ..._buildNewPasswordSection(theme, strengthColor),
    ];
  }

  List<Widget> _buildNewPasswordSection(ThemeData theme, Color strengthColor) {
    return [
      TextFormField(
        controller: _newController,
        obscureText: _obscureNew,
        enabled: !widget.isLoading,
        decoration: InputDecoration(
          labelText: 'Kata Sandi Baru',
          prefixIcon: const Icon(Icons.key_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureNew
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _obscureNew = !_obscureNew),
          ),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (text.isEmpty) return 'Kata sandi baru wajib diisi';
          if (text.length < 8) return 'Minimal 8 karakter';
          if (_mode == ResetPasswordMode.currentPassword &&
              widget.requireCurrentPassword &&
              text == _currentController.text.trim()) {
            return 'Kata sandi baru harus berbeda dari yang lama';
          }
          return null;
        },
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _passwordStrength,
                minHeight: 6,
                backgroundColor: theme.dividerColor.withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation<Color>(strengthColor),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _strengthLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: strengthColor,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _confirmController,
        obscureText: _obscureConfirm,
        enabled: !widget.isLoading,
        decoration: InputDecoration(
          labelText: 'Konfirmasi Kata Sandi Baru',
          prefixIcon: const Icon(Icons.verified_user_outlined),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirm
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Konfirmasi kata sandi wajib diisi';
          }
          if (value.trim() != _newController.text.trim()) {
            return 'Konfirmasi kata sandi tidak cocok';
          }
          return null;
        },
      ),
    ];
  }

  Widget _buildSubmitButton() {
    final (label, icon) = switch (_mode) {
      ResetPasswordMode.currentPassword => (
        widget.isLoading ? 'Menyimpan...' : 'Simpan Kata Sandi Baru',
        Icons.save_outlined,
      ),
      ResetPasswordMode.forgotEmail => (
        widget.isLoading
            ? 'Mengirim...'
            : (_emailSent ? 'Kirim Ulang Tautan Email' : 'Kirim Tautan Reset'),
        Icons.send_outlined,
      ),
      ResetPasswordMode.forgotOtp => (
        widget.isLoading ? 'Memverifikasi...' : 'Verifikasi OTP & Reset Sandi',
        Icons.verified_outlined,
      ),
    };

    final disabled =
        widget.isLoading ||
        (_mode == ResetPasswordMode.forgotEmail && _resendSeconds > 0);

    return FilledButton.icon(
      onPressed: disabled ? null : _handlePrimaryAction,
      icon: widget.isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
