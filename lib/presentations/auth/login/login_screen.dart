import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

/// Hasil validasi akses setelah login Firebase Auth berhasil.
/// Digunakan agar satu `LoginScreen` bisa memakai role guard berbeda-beda
/// di tiap proyek (Matrix Sphere, Seller Sphere, Shop Sphere, Admin Mikrotik,
/// maupun Client Connect).
class LoginAccessResult {
  final bool isAllowed;
  final String? rejectMessage;
  final bool signOutOnReject;
  final String? redirectToRoute;
  final String? actionLabel;
  final String? actionRoute;

  const LoginAccessResult.allow()
      : isAllowed = true,
        rejectMessage = null,
        signOutOnReject = false,
        redirectToRoute = null,
        actionLabel = null,
        actionRoute = null;

  const LoginAccessResult.deny(
    this.rejectMessage, {
    this.signOutOnReject = true,
    this.redirectToRoute,
    this.actionLabel,
    this.actionRoute,
  }) : isAllowed = false;
}

class LoginScreen extends StatefulWidget {
  final MatrixAppSource appSource;
  final String? title;
  final String? portalLabel;
  final String successRoute;
  final VoidCallback? onBack;
  final VoidCallback? onSwitchPortal;
  final bool showLoginOptions;
  final bool showLoginMethods;
  final bool enableGoogleLogin;
  final String initialMethod;
  final String? forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? shopRegisterRoute;
  final List<String>? loginNotes;

  /// Callback opsional untuk mengecek role guard spesifik proyek setelah
  /// Firebase Auth berhasil. Jika `null`, login langsung dilanjutkan.
  final Future<LoginAccessResult> Function(User user)? onValidateAccess;

  /// Callback opsional untuk mengambil (dan menghapus) pesan penolakan akses
  /// dari router/role guard agar ditampilkan pada layar login.
  final String? Function()? consumeRejectMessage;

  /// Listenable opsional yang memberi tahu layar login saat ada pesan
  /// penolakan akses baru ketika layar login sudah ter-mount.
  final Listenable? rejectMessageListenable;

  const LoginScreen({
    super.key,
    this.appSource = MatrixAppSource.matrixSphere,
    this.title,
    this.portalLabel,
    this.successRoute = AppRoutes.home,
    this.onBack,
    this.onSwitchPortal,
    this.showLoginOptions = false,
    this.showLoginMethods = true,
    this.enableGoogleLogin = true,
    this.initialMethod = 'email',
    this.forgotPasswordRoute,
    this.userRegisterRoute,
    this.shopRegisterRoute,
    this.loginNotes,
    this.onValidateAccess,
    this.consumeRejectMessage,
    this.rejectMessageListenable,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AuthService _authService = AuthService();
  final UnifiedService _unifiedService = UnifiedService.instance;

  bool _isLoading = false;
  String? _errorMessage;
  late String _loginMethod;

  String? _verificationId;
  String? _phoneVerificationTarget;
  bool _isOtpSent = false;
  int _resendCountdown = 0;
  Timer? _resendTimer;

  String get _resolvedPortalLabel =>
      (widget.portalLabel?.trim().isNotEmpty == true)
          ? widget.portalLabel!.trim()
          : widget.appSource.label;

  String get _resolvedTitle => (widget.title?.trim().isNotEmpty == true)
      ? widget.title!.trim()
      : 'Login $_resolvedPortalLabel';

  @override
  void initState() {
    super.initState();
    _loginMethod = widget.initialMethod == 'phone' ? 'phone' : 'email';
    widget.rejectMessageListenable?.addListener(_schedulePullRejectMessage);
    _schedulePullRejectMessage();
    _unifiedService.setCurrentRoute(AppRoutes.login);
    unawaited(
      _unifiedService.logScreenView(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        screenName: 'login_screen',
        screenClass: 'LoginScreen',
      ),
    );
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rejectMessageListenable != widget.rejectMessageListenable) {
      oldWidget.rejectMessageListenable?.removeListener(
        _schedulePullRejectMessage,
      );
      widget.rejectMessageListenable?.addListener(_schedulePullRejectMessage);
      _schedulePullRejectMessage();
    }
    if (oldWidget.initialMethod != widget.initialMethod &&
        (widget.initialMethod == 'phone' || widget.initialMethod == 'email')) {
      _loginMethod = widget.initialMethod;
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    widget.rejectMessageListenable?.removeListener(_schedulePullRejectMessage);
    super.dispose();
  }

  void _schedulePullRejectMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _pullRejectMessage());
  }

  void _pullRejectMessage() {
    if (!mounted) return;
    final msg = widget.consumeRejectMessage?.call()?.trim();
    if (msg == null || msg.isEmpty) return;
    setState(() {
      _isLoading = false;
      _errorMessage = msg;
    });
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendCountdown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown <= 1) {
        timer.cancel();
        setState(() => _resendCountdown = 0);
      } else {
        setState(() => _resendCountdown--);
      }
    });
  }

  String _normalizePhoneNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s\-]'), '');
    if (cleaned.startsWith('+')) return cleaned;
    if (cleaned.startsWith('0')) return '+62${cleaned.substring(1)}';
    if (cleaned.startsWith('62')) return '+$cleaned';
    return '+62$cleaned';
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password tidak sesuai.';
      case 'invalid-phone-number':
        return 'Format nomor HP tidak valid. Gunakan format +628... atau 08...';
      case 'invalid-verification-code':
        return 'Kode OTP tidak sesuai. Periksa kembali SMS yang masuk.';
      case 'invalid-verification-id':
      case 'session-expired':
        return 'Sesi OTP telah berakhir. Silakan kirim ulang kode OTP.';
      case 'quota-exceeded':
        return 'Kuota SMS OTP sementara habis. Coba lagi beberapa saat.';
      case 'account-exists-with-different-credential':
        return 'Akun sudah terdaftar dengan metode login lain.';
      case 'popup-blocked':
        return 'Popup login diblokir browser. Izinkan popup untuk melanjutkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba lagi beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi jaringan bermasalah. Periksa internet Anda.';
      case 'operation-not-allowed':
        return 'Metode login ini belum diaktifkan di Firebase Console.';
      default:
        return e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Gagal masuk (${e.code}).';
    }
  }

  Future<void> _completePostSignIn(User user, {required String method}) async {
    final validator = widget.onValidateAccess;
    if (validator != null) {
      final guardResult = await validator(user);
      if (!guardResult.isAllowed) {
        if (guardResult.signOutOnReject) {
          await _auth.signOut();
          matrixSessionAuth.signOutSession();
        }
        if (!mounted) return;
        final message = guardResult.rejectMessage ??
            'Akses ditolak: akun Anda belum memenuhi syarat akses $_resolvedPortalLabel.';
        final redirectRoute = guardResult.redirectToRoute?.trim();
        if (redirectRoute != null && redirectRoute.isNotEmpty) {
          final router = GoRouter.of(context);
          final actionLabel = guardResult.actionLabel?.trim();
          final actionRoute = guardResult.actionRoute?.trim();
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(message),
                duration: const Duration(seconds: 6),
                action: (actionLabel != null &&
                        actionLabel.isNotEmpty &&
                        actionRoute != null &&
                        actionRoute.isNotEmpty)
                    ? SnackBarAction(
                        label: actionLabel,
                        onPressed: () => router.push(actionRoute),
                      )
                    : null,
              ),
            );
          context.go(redirectRoute);
          return;
        }
        setState(() {
          _isLoading = false;
          _errorMessage = message;
        });
        return;
      }
    }

    await matrixSessionAuth.syncWithFirebaseAuth(auth: _auth);
    await _unifiedService.bindUser(user.uid, app: widget.appSource);
    await _unifiedService.setUserContext(
      appKey: widget.appSource.key,
      appLabel: widget.appSource.label,
      uid: user.uid,
    );
    await _unifiedService.logEvent(
      appKey: widget.appSource.key,
      appLabel: widget.appSource.label,
      eventName: '${widget.appSource.key}_login_success',
      route: AppRoutes.login,
      params: <String, Object?>{
        'portal': _resolvedPortalLabel,
        'method': method,
      },
    );

    if (!mounted) return;
    context.go(widget.successRoute);
  }

  Future<void> _handleSubmit(String identifier, String password) async {
    if (_loginMethod != 'email') return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: identifier,
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw StateError('Sesi pengguna tidak ditemukan setelah login.');
      }

      await _completePostSignIn(user, method: 'email');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _mapFirebaseAuthError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Terjadi kesalahan saat login: $e';
      });
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authService.signInWithGoogle();
      await _completePostSignIn(user, method: 'google');
    } on AuthCancelledException {
      if (!mounted) return;
      setState(() => _isLoading = false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _mapFirebaseAuthError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal masuk dengan Google: $e';
      });
    }
  }

  Future<void> _handleSendPhoneOtp(String rawPhone) async {
    if (_isLoading) return;

    final normalizedPhone = _normalizePhoneNumber(rawPhone);
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final verificationId = await _authService.sendPhoneOtp(
        phoneNumber: normalizedPhone,
        onAutoVerified: (user) {
          if (!mounted) return;
          unawaited(_completePostSignIn(user, method: 'phone_auto'));
        },
      );

      if (!mounted) return;
      setState(() {
        _verificationId = verificationId;
        _phoneVerificationTarget = normalizedPhone;
        _isOtpSent = true;
        _isLoading = false;
      });
      _startResendCountdown();
      showCenterSnackBar(
        context,
        'Kode OTP dikirim ke $normalizedPhone.',
        isSuccess: true,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _mapFirebaseAuthError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal mengirim OTP: $e';
      });
    }
  }

  Future<void> _handleVerifyPhoneOtp(String smsCode) async {
    if (_isLoading) return;

    final verificationId = _verificationId;
    if (verificationId == null || verificationId.isEmpty) {
      setState(() {
        _errorMessage = 'Sesi OTP tidak ditemukan. Kirim ulang kode OTP.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authService.verifyPhoneOtp(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      _resendTimer?.cancel();
      await _completePostSignIn(user, method: 'phone_otp');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _mapFirebaseAuthError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memverifikasi OTP: $e';
      });
    }
  }

  void _handleResetPhoneOtp() {
    _resendTimer?.cancel();
    setState(() {
      _verificationId = null;
      _phoneVerificationTarget = null;
      _isOtpSent = false;
      _resendCountdown = 0;
      _errorMessage = null;
    });
  }

  void _handleOpenRoute(String route) {
    if (route.trim().isEmpty) return;
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        title: _resolvedTitle,
        onBack:
            widget.onBack ?? (canPop ? () => Navigator.of(context).pop() : null),
      ),
      body: SafeArea(
        child: LoginBody(
          portalLabel: _resolvedPortalLabel,
          isLoading: _isLoading,
          errorMessage: _errorMessage,
          initialMethod: _loginMethod,
          isOtpSent: _isOtpSent,
          phoneVerificationTarget: _phoneVerificationTarget,
          resendCountdown: _resendCountdown,
          onDismissError: () {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
          onSubmit: _handleSubmit,
          onSendPhoneOtp: _handleSendPhoneOtp,
          onVerifyPhoneOtp: _handleVerifyPhoneOtp,
          onResetPhoneOtp: _handleResetPhoneOtp,
          onGoogleSignIn: widget.enableGoogleLogin ? _handleGoogleSignIn : null,
          onSelectLoginMethod: (method) {
            setState(() {
              _loginMethod = method;
              _errorMessage = null;
            });
          },
          onOpenRoute: _handleOpenRoute,
          onSwitchPortal: widget.onSwitchPortal,
          showLoginOptions: widget.showLoginOptions,
          showLoginMethods: widget.showLoginMethods,
          enableLogin: true,
          enableGoogleLogin: widget.enableGoogleLogin,
          forgotPasswordRoute: widget.forgotPasswordRoute,
          userRegisterRoute: widget.userRegisterRoute,
          shopRegisterRoute: widget.shopRegisterRoute,
          loginNotes: widget.loginNotes,
        ),
      ),
    );
  }
}
