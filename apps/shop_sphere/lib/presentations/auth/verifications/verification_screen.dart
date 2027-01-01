import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/verification_appbar.dart';
import 'widgets/verification_body.dart';

export 'widgets/verification_body.dart' show VerificationMethod;

class VerificationScreen extends StatefulWidget {
  final String targetContact;
  final VerificationMethod method;
  final bool autoSendEmail;
  final bool allowLinkGoogle;
  final VoidCallback? onVerified;

  const VerificationScreen({
    super.key,
    required this.targetContact,
    this.method = VerificationMethod.emailLink,
    this.autoSendEmail = false,
    this.allowLinkGoogle = true,
    this.onVerified,
  });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final AuthService _authService = AuthService();
  final UnifiedService _unifiedService = UnifiedService.instance;

  bool _isLoading = false;
  bool _isResending = false;
  bool _isLinkingGoogle = false;
  String? _error;
  String? _resolvedTarget;

  String get _contactLabel {
    final explicit = widget.targetContact.trim();
    if (explicit.isNotEmpty) return explicit;
    return _resolvedTarget ?? _auth.currentUser?.email?.trim() ?? '';
  }

  @override
  void initState() {
    super.initState();
    _resolvedTarget = _auth.currentUser?.email?.trim();
    if (widget.method == VerificationMethod.emailLink && widget.autoSendEmail) {
      unawaited(_sendVerificationEmail(isInitial: true));
    }
  }

  Future<void> _syncVerifiedFlagToRtdb(User user) async {
    await _db.ref('users/${user.uid}').update(<String, Object?>{
      'emailVerified': true,
      'emailVerifiedAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });
  }

  void _completeVerification() {
    if (!mounted) return;
    if (widget.onVerified != null) {
      widget.onVerified!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      AppNavigation.goToHome(context);
    }
  }

  Future<void> _sendVerificationEmail({bool isInitial = false}) async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _error = 'Sesi login tidak ditemukan.');
      return;
    }
    if (user.emailVerified) {
      await _syncVerifiedFlagToRtdb(user);
      if (!mounted) return;
      showCenterSnackBar(context, 'Email Anda sudah terverifikasi.', isSuccess: true);
      _completeVerification();
      return;
    }

    setState(() {
      _isResending = !isInitial;
      _error = null;
    });
    try {
      await user.sendEmailVerification();
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Email verifikasi dikirim ke ${user.email ?? _contactLabel}.',
        isSuccess: true,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.code == 'too-many-requests'
            ? 'Terlalu sering meminta email. Tunggu sebentar lalu coba lagi.'
            : 'Gagal mengirim email verifikasi: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal mengirim email verifikasi: $e');
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _error = 'Sesi login tidak ditemukan.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      if (!refreshed.emailVerified) {
        if (!mounted) return;
        setState(() {
          _error =
              'Email belum terverifikasi. Silakan buka kotak masuk/spam lalu klik tautan verifikasi.';
        });
        return;
      }

      await refreshed.getIdToken(true);
      await _syncVerifiedFlagToRtdb(refreshed);
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.shopSphere.key,
              appLabel: MatrixAppSource.shopSphere.label,
              eventName: 'email_verification_completed',
              params: <String, Object?>{'uid': refreshed.uid},
            )
            .catchError((_) {}),
      );

      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Email berhasil diverifikasi!',
        isSuccess: true,
      );
      _completeVerification();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Gagal memeriksa status verifikasi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLinkGoogle() async {
    if (_isLinkingGoogle || _isLoading) return;
    setState(() {
      _isLinkingGoogle = true;
      _error = null;
    });

    try {
      final result = await _authService.linkWithGoogle();
      if (!mounted) return;
      showCenterSnackBar(
        context,
        result.alreadyLinked
            ? 'Akun Google sudah terhubung.'
            : 'Akun berhasil ditautkan ke Google (${result.email ?? '-'}).',
        isSuccess: true,
      );
      if (result.user.emailVerified) {
        _completeVerification();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _isLinkingGoogle = false);
    }
  }

  Future<void> _verifyOtp(String code) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // Fallback OTP hanya menampilkan status informatif; OTP SMS asli lewat AuthService.verifyPhoneOtp.
      if (!mounted) return;
      setState(() {
        _error =
            'Gunakan metode verifikasi email atau tautkan akun Google untuk verifikasi akun.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEmail = widget.method == VerificationMethod.emailLink;

    return Scaffold(
      appBar: VerificationAppBar(
        title: isEmail ? 'Verifikasi Email' : 'Verifikasi OTP',
      ),
      body: Column(
        children: [
          Expanded(
            child: VerificationBody(
              targetContact: _contactLabel,
              method: widget.method,
              isLoading: _isLoading,
              isResending: _isResending,
              errorMessage: _error,
              onVerifyOtp: _verifyOtp,
              onResend: () => _sendVerificationEmail(),
              onCheckEmailVerified: _checkEmailVerified,
            ),
          ),
          if (isEmail && widget.allowLinkGoogle)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('atau verifikasi cepat'),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: (_isLinkingGoogle || _isLoading)
                          ? null
                          : () => unawaited(_handleLinkGoogle()),
                      icon: _isLinkingGoogle
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.g_mobiledata_rounded, size: 24),
                      label: Text(
                        _isLinkingGoogle
                            ? 'Menautkan Google...'
                            : 'Tautkan & Verifikasi dengan Google',
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: (_isLoading || _isLinkingGoogle)
                          ? null
                          : _completeVerification,
                      child: const Text('Lanjut dulu, verifikasi nanti'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
