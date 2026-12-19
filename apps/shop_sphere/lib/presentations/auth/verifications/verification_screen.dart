import 'package:flutter/material.dart';

import 'widgets/verification_appbar.dart';
import 'widgets/verification_body.dart';

class VerificationScreen extends StatefulWidget {
  final String targetContact;
  final VerificationMethod method;

  const VerificationScreen({
    super.key,
    required this.targetContact,
    this.method = VerificationMethod.otp,
  });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _isLoading = false;
  bool _isResending = false;
  String? _error;

  Future<void> _verifyOtp(String code) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Kode OTP tidak valid atau kedaluwarsa.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _isResending = true;
      _error = null;
    });
    try {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: VerificationAppBar(
        title: widget.method == VerificationMethod.otp
            ? 'Verifikasi OTP'
            : 'Verifikasi Email',
      ),
      body: VerificationBody(
        targetContact: widget.targetContact,
        method: widget.method,
        isLoading: _isLoading,
        isResending: _isResending,
        errorMessage: _error,
        onVerifyOtp: _verifyOtp,
        onResend: _resend,
        onCheckEmailVerified: () async => Navigator.of(context).pop(true),
      ),
    );
  }
}
