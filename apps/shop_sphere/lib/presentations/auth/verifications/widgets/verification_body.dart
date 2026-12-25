import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum VerificationMethod {
  otp,
  emailLink,
}

class VerificationBody extends StatefulWidget {
  final String targetContact;
  final VerificationMethod method;
  final int otpLength;
  final int resendCooldownSeconds;
  final bool isLoading;
  final bool isResending;
  final String? errorMessage;
  final Future<void> Function(String code)? onVerifyOtp;
  final Future<void> Function()? onResend;
  final Future<void> Function()? onCheckEmailVerified;

  const VerificationBody({
    super.key,
    required this.targetContact,
    this.method = VerificationMethod.otp,
    this.otpLength = 6,
    this.resendCooldownSeconds = 60,
    this.isLoading = false,
    this.isResending = false,
    this.errorMessage,
    this.onVerifyOtp,
    this.onResend,
    this.onCheckEmailVerified,
  }) : assert(otpLength >= 4 && otpLength <= 8);

  @override
  State<VerificationBody> createState() => _VerificationBodyState();
}

class _VerificationBodyState extends State<VerificationBody> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _timer;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(widget.otpLength, (_) => FocusNode());
    _startCooldown(widget.resendCooldownSeconds);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    if (seconds <= 0) {
      setState(() => _remainingSeconds = 0);
      return;
    }
    setState(() => _remainingSeconds = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  bool get _isOtpComplete =>
      _otpCode.length == widget.otpLength &&
      RegExp(r'^\d+$').hasMatch(_otpCode);

  void _handleDigitChanged(int index, String value) {
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');

    // Dukungan paste kode penuh (misalnya 6 digit sekaligus)
    if (digitsOnly.length > 1) {
      final chars = digitsOnly.split('');
      for (var i = 0; i < widget.otpLength; i++) {
        _controllers[i].text = i < chars.length ? chars[i] : '';
      }
      final nextIndex =
          chars.length < widget.otpLength ? chars.length : widget.otpLength - 1;
      _focusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    _controllers[index].text = digitsOnly;
    if (digitsOnly.isNotEmpty && index < widget.otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {});
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _submitOtp() async {
    if (widget.isLoading || !_isOtpComplete) return;
    await widget.onVerifyOtp?.call(_otpCode);
  }

  Future<void> _handleResend() async {
    if (widget.isResending || _remainingSeconds > 0) return;
    await widget.onResend?.call();
    if (!mounted) return;
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes.first.requestFocus();
    _startCooldown(widget.resendCooldownSeconds);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOtp = widget.method == VerificationMethod.otp;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner Informasi Target
          Card(
            elevation: 0,
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    isOtp
                        ? Icons.phonelink_lock_outlined
                        : Icons.mark_email_unread_outlined,
                    size: 32,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isOtp ? 'Masukkan Kode OTP' : 'Cek Kotak Masuk Email',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isOtp
                              ? 'Kode ${widget.otpLength} digit dikirim ke ${widget.targetContact}'
                              : 'Tautan verifikasi dikirim ke ${widget.targetContact}. Klik tautan lalu konfirmasi.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Konten Utama
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: isOtp
                  ? _buildOtpInputs(theme)
                  : _buildEmailLinkStatus(theme),
            ),
          ),

          if (widget.errorMessage != null && widget.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.errorMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Tombol Aksi Utama
          FilledButton.icon(
            onPressed: widget.isLoading
                ? null
                : (isOtp
                    ? (_isOtpComplete ? _submitOtp : null)
                    : widget.onCheckEmailVerified),
            icon: widget.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    isOtp
                        ? Icons.verified_user_outlined
                        : Icons.check_circle_outline,
                  ),
            label: Text(
              widget.isLoading
                  ? 'Memverifikasi...'
                  : (isOtp ? 'Verifikasi Kode' : 'Saya Sudah Verifikasi'),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Tombol Kirim Ulang & Timer
          TextButton.icon(
            onPressed: (widget.isResending || _remainingSeconds > 0)
                ? null
                : _handleResend,
            icon: widget.isResending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, size: 18),
            label: Text(
              _remainingSeconds > 0
                  ? 'Kirim ulang dalam $_remainingSeconds detik'
                  : 'Kirim Ulang Verifikasi',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpInputs(ThemeData theme) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(widget.otpLength, (index) {
            return SizedBox(
              width: 46,
              height: 56,
              child: Focus(
                onKeyEvent: (_, event) => _handleKeyEvent(index, event),
                child: TextField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  enabled: !widget.isLoading,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  maxLength: index == 0 ? widget.otpLength : 1,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (value) => _handleDigitChanged(index, value),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Text(
          'Tip: Anda bisa menempelkan (paste) kode ${widget.otpLength} digit sekaligus.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEmailLinkStatus(ThemeData theme) {
    return Column(
      children: [
        Icon(
          Icons.mark_email_read_outlined,
          size: 44,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 10),
        Text(
          'Menunggu Konfirmasi Email',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          'Periksa folder Inbox atau Spam/Junk pada ${widget.targetContact}, lalu tekan tombol konfirmasi di bawah.',
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
