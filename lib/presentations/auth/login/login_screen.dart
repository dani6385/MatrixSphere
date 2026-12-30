import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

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
    this.showLoginMethods = false,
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
  final UnifiedService _unifiedService = UnifiedService.instance;

  bool _isLoading = false;
  String? _errorMessage;
  String _loginMethod = 'email';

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
  }

  @override
  void dispose() {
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
      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba lagi beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi jaringan bermasalah. Periksa internet Anda.';
      default:
        return e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Gagal masuk (${e.code}).';
    }
  }

  Future<void> _handleSubmit(String identifier, String password) async {
    if (_loginMethod != 'email') {
      setState(() {
        _errorMessage = 'Metode SSO / ID belum diaktifkan. Gunakan Email.';
      });
      return;
    }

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

      // Evaluasi role guard khusus proyek bila disediakan oleh router.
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
      await _unifiedService.bindUser(
        user.uid,
        app: widget.appSource,
      );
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
        params: <String, Object?>{'portal': _resolvedPortalLabel},
      );

      if (!mounted) return;
      context.go(widget.successRoute);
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
        onBack: widget.onBack ?? (canPop ? () => Navigator.of(context).pop() : null),
      ),
      body: SafeArea(
        child: LoginBody(
          portalLabel: _resolvedPortalLabel,
          isLoading: _isLoading,
          errorMessage: _errorMessage,
          onDismissError: () {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
          onSubmit: _handleSubmit,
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
          forgotPasswordRoute: widget.forgotPasswordRoute,
          userRegisterRoute: widget.userRegisterRoute,
          shopRegisterRoute: widget.shopRegisterRoute,
          loginNotes: widget.loginNotes,
        ),
      ),
    );
  }
}
