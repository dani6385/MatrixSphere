import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginBody extends StatefulWidget {
  final String portalLabel;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onDismissError;
  final Future<void> Function(String identifier, String password) onSubmit;
  final Future<void> Function(String phoneNumber)? onSendPhoneOtp;
  final Future<void> Function(String smsCode)? onVerifyPhoneOtp;
  final VoidCallback? onResetPhoneOtp;
  final Future<void> Function()? onGoogleSignIn;
  final ValueChanged<String>? onSelectLoginMethod;
  final ValueChanged<String>? onOpenRoute;
  final VoidCallback? onSwitchPortal;
  final bool showLoginOptions;
  final bool showLoginMethods;
  final bool enableLogin;
  final bool enableGoogleLogin;
  final String initialMethod;
  final bool isOtpSent;
  final String? phoneVerificationTarget;
  final int resendCountdown;
  final String? forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? shopRegisterRoute;
  final List<String>? loginNotes;

  const LoginBody({
    super.key,
    this.portalLabel = 'MatrixSphere',
    required this.isLoading,
    required this.errorMessage,
    this.onDismissError,
    required this.onSubmit,
    this.onSendPhoneOtp,
    this.onVerifyPhoneOtp,
    this.onResetPhoneOtp,
    this.onGoogleSignIn,
    this.onSelectLoginMethod,
    this.onOpenRoute,
    this.onSwitchPortal,
    this.showLoginOptions = false,
    this.showLoginMethods = true,
    this.enableLogin = true,
    this.enableGoogleLogin = true,
    this.initialMethod = 'email',
    this.isOtpSent = false,
    this.phoneVerificationTarget,
    this.resendCountdown = 0,
    this.forgotPasswordRoute,
    this.userRegisterRoute,
    this.shopRegisterRoute,
    this.loginNotes,
  });

  @override
  State<LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<LoginBody> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _obscurePassword = true;
  late String _selectedMethod;

  @override
  void initState() {
    super.initState();
    _selectedMethod = widget.initialMethod == 'phone' ? 'phone' : 'email';
  }

  @override
  void didUpdateWidget(covariant LoginBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMethod != widget.initialMethod &&
        (widget.initialMethod == 'phone' || widget.initialMethod == 'email')) {
      _selectedMethod = widget.initialMethod;
    }
    if (oldWidget.isOtpSent && !widget.isOtpSent) {
      _otpController.clear();
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await widget.onSubmit(
      _emailController.text.trim(),
      _passwordController.text,
    );
  }

  Future<void> _sendOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await widget.onSendPhoneOtp?.call(_phoneController.text.trim());
  }

  Future<void> _verifyOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await widget.onVerifyPhoneOtp?.call(_otpController.text.trim());
  }

  List<String> get _resolvedLoginNotes {
    final customNotes = widget.loginNotes;
    if (customNotes != null && customNotes.isNotEmpty) {
      return customNotes;
    }
    return [
      'Akun Terdaftar ${widget.portalLabel}:',
      '• Gunakan Email, akun Google, atau Nomor HP (SMS OTP)',
      '• Pastikan akun Anda memiliki izin akses ke ${widget.portalLabel}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = colorScheme.primary;
    final hasError =
        widget.errorMessage != null && widget.errorMessage!.trim().isNotEmpty;
    final isPhoneMethod = _selectedMethod == 'phone';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                // Ikon gembok + user
                Center(
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 74,
                          color: accent.withValues(alpha: 0.92),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLowest,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isPhoneMethod
                                  ? Icons.phone_android_rounded
                                  : Icons.person_rounded,
                              size: 26,
                              color: accent.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Selamat Datang',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masuk untuk mengakses dashboard ${widget.portalLabel}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),

                // Pilihan ganti portal (opsional)
                if (widget.showLoginOptions &&
                    widget.onSwitchPortal != null) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: ActionChip(
                      avatar: Icon(Icons.swap_horiz_rounded, color: accent),
                      label: Text('Portal: ${widget.portalLabel}'),
                      onPressed: widget.isLoading
                          ? null
                          : widget.onSwitchPortal,
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Kartu referensi akun
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.30)),
                  ),
                  child: DefaultTextStyle(
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: colorScheme.onSurface,
                      height: 1.45,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final line in _resolvedLoginNotes) Text(line),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Metode masuk: Email / Nomor HP (OTP)
                if (widget.showLoginMethods) ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'email',
                        label: Text('Email'),
                        icon: Icon(Icons.mail_outline_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: 'phone',
                        label: Text('No. HP'),
                        icon: Icon(Icons.phone_android_rounded, size: 18),
                      ),
                    ],
                    selected: {_selectedMethod},
                    onSelectionChanged: widget.isLoading
                        ? null
                        : (selection) {
                            final method = selection.first;
                            setState(() => _selectedMethod = method);
                            widget.onSelectLoginMethod?.call(method);
                          },
                  ),
                  const SizedBox(height: 16),
                ],

                // Banner error
                if (hasError) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.error,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.errorMessage!.trim(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (widget.onDismissError != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: widget.onDismissError,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                if (!isPhoneMethod) ...[
                  // ======================= EMAIL & PASSWORD =======================
                  TextFormField(
                    controller: _emailController,
                    enabled: !widget.isLoading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => widget.onDismissError?.call(),
                    decoration: InputDecoration(
                      labelText: 'Email',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      if (text.isEmpty) return 'Email wajib diisi.';
                      if (!text.contains('@')) {
                        return 'Gunakan alamat email yang valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _passwordController,
                    enabled: !widget.isLoading,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => widget.onDismissError?.call(),
                    onFieldSubmitted: (_) => _submitEmail(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: widget.isLoading
                            ? null
                            : () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password wajib diisi.';
                      }
                      return null;
                    },
                  ),

                  if (widget.forgotPasswordRoute != null) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: widget.isLoading
                            ? null
                            : () => widget.onOpenRoute?.call(
                                widget.forgotPasswordRoute!,
                              ),
                        child: const Text('Lupa Password?'),
                      ),
                    ),
                  ] else
                    const SizedBox(height: 22),

                  if (widget.enableLogin)
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        onPressed: widget.isLoading ? null : _submitEmail,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: widget.isLoading
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                ] else ...[
                  // ======================= PHONE NUMBER OTP =======================
                  TextFormField(
                    controller: _phoneController,
                    enabled: !widget.isLoading && !widget.isOtpSent,
                    keyboardType: TextInputType.phone,
                    textInputAction: widget.isOtpSent
                        ? TextInputAction.next
                        : TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                    ],
                    onChanged: (_) => widget.onDismissError?.call(),
                    onFieldSubmitted: widget.isOtpSent ? null : (_) => _sendOtp(),
                    decoration: InputDecoration(
                      labelText: 'Nomor HP (SMS OTP)',
                      hintText: 'Contoh: 081234567890 atau +6281234567890',
                      helperText:
                          'Nomor awalan 08 otomatis diubah ke format +62.',
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (value) {
                      final digits = (value ?? '').replaceAll(
                        RegExp(r'[^0-9]'),
                        '',
                      );
                      if (digits.length < 9 || digits.length > 15) {
                        return 'Masukkan nomor HP yang valid (9-15 digit).';
                      }
                      return null;
                    },
                  ),
                  if (widget.isOtpSent) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.green.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.sms_outlined,
                            color: Colors.green.shade700,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Kode OTP telah dikirim ke '
                              '${widget.phoneVerificationTarget ?? _phoneController.text.trim()}.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _otpController,
                      enabled: !widget.isLoading,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (_) => widget.onDismissError?.call(),
                      onFieldSubmitted: (_) => _verifyOtp(),
                      decoration: InputDecoration(
                        labelText: 'Kode OTP (6 digit)',
                        hintText: '123456',
                        prefixIcon: const Icon(Icons.pin_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (value) {
                        if (!widget.isOtpSent) return null;
                        final code = (value ?? '').trim();
                        if (code.length != 6) {
                          return 'Masukkan 6 digit kode OTP.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: widget.isLoading
                              ? null
                              : widget.onResetPhoneOtp,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Ganti Nomor'),
                        ),
                        TextButton(
                          onPressed:
                              (widget.isLoading || widget.resendCountdown > 0)
                              ? null
                              : () => widget.onSendPhoneOtp?.call(
                                  _phoneController.text.trim(),
                                ),
                          child: Text(
                            widget.resendCountdown > 0
                                ? 'Kirim Ulang (${widget.resendCountdown}d)'
                                : 'Kirim Ulang OTP',
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: widget.isLoading
                          ? null
                          : (widget.isOtpSent ? _verifyOtp : _sendOtp),
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: widget.isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: colorScheme.onPrimary,
                              ),
                            )
                          : Icon(
                              widget.isOtpSent
                                  ? Icons.verified_user_outlined
                                  : Icons.sms_outlined,
                            ),
                      label: Text(
                        widget.isOtpSent
                            ? 'Verifikasi & Masuk'
                            : 'Kirim Kode OTP',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],

                // ======================= GOOGLE SIGN-IN =======================
                if (widget.enableGoogleLogin &&
                    widget.onGoogleSignIn != null) ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'atau',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: widget.isLoading
                          ? null
                          : () => widget.onGoogleSignIn?.call(),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: colorScheme.outlineVariant),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const _GoogleBadge(),
                      label: const Text(
                        'Lanjutkan dengan Google',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],

                // Registrasi User
                if (widget.userRegisterRoute != null) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: widget.isLoading
                        ? null
                        : () => widget.onOpenRoute?.call(
                            widget.userRegisterRoute!,
                          ),
                    child: const Text('Belum punya akun? Daftar Akun'),
                  ),
                ],

                // Registrasi Toko
                if (widget.shopRegisterRoute != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: widget.isLoading
                        ? null
                        : () => widget.onOpenRoute?.call(
                            widget.shopRegisterRoute!,
                          ),
                    icon: const Icon(Icons.storefront_rounded),
                    label: const Text('Daftar Toko Baru'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: accent),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontSize: 14,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}
