// matrixsphere/lib/presentations/auth/options/login_option_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/auth/login/login_screen.dart'
    show LoginAccessResult;
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/login_option_appbar.dart';
import 'widgets/login_option_body.dart';

class LoginOptionScreen extends StatefulWidget {
  final MatrixAppSource appSource;
  final String? portalLabel;
  final String successRoute;
  final String? helpText;
  final String? activeSessionHint;
  final String? forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? guestRoute;
  final Future<LoginAccessResult> Function(User user)? onValidateAccess;

  const LoginOptionScreen({
    super.key,
    this.appSource = MatrixAppSource.matrixSphere,
    this.portalLabel,
    this.successRoute = AppRoutes.home,
    this.helpText,
    this.activeSessionHint,
    this.forgotPasswordRoute,
    this.userRegisterRoute,
    this.guestRoute,
    this.onValidateAccess,
  });

  @override
  State<LoginOptionScreen> createState() => _LoginOptionScreenState();
}

class _LoginOptionScreenState extends State<LoginOptionScreen> {
  bool _isLoading = false;
  bool _isInitializingGuest = false;
  String? _guestUid;
  LoginOptionType? _selectedOption;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    unawaited(_ensureGuestSession());
  }

  /// Menginisialisasi sesi tamu (`signInAnonymously`) begitu Login Option
  /// dibuka bila pengguna belum memiliki sesi Firebase Auth aktif, sehingga
  /// UID langsung tersedia untuk telemetri dan proses pendaftaran/upgrade.
  Future<void> _ensureGuestSession() async {
    final auth = FirebaseAuth.instance;
    final existing = auth.currentUser;
    if (existing != null) {
      if (existing.isAnonymous && mounted) {
        setState(() => _guestUid = existing.uid);
      }
      return;
    }

    if (mounted) {
      setState(() => _isInitializingGuest = true);
    }

    try {
      final credential = await auth.signInAnonymously();
      final user = credential.user;
      if (user == null) return;

      await user.getIdToken(true);
      await UnifiedService.instance.bindUser(user.uid, app: widget.appSource);
      await UnifiedService.instance.setUserContext(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        uid: user.uid,
        role: 'guest',
      );
      unawaited(
        UnifiedService.instance
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: '${widget.appSource.key}_auto_guest_initialized',
              route: AppRoutes.loginOption,
              params: <String, Object?>{
                'uid': user.uid,
                'is_anonymous': true,
              },
            )
            .catchError((_) {}),
      );

      if (mounted) {
        setState(() => _guestUid = user.uid);
      }
    } catch (e, st) {
      debugPrint('[LOGIN_OPTION_GUEST_INIT] $e\n$st');
    } finally {
      if (mounted) {
        setState(() => _isInitializingGuest = false);
      }
    }
  }

  String get _resolvedPortalLabel =>
      (widget.portalLabel?.trim().isNotEmpty == true)
          ? widget.portalLabel!.trim()
          : widget.appSource.label;

  String get _resolvedHelpText {
    if (widget.helpText != null && widget.helpText!.trim().isNotEmpty) {
      return widget.helpText!.trim();
    }
    if (widget.appSource == MatrixAppSource.matrixSphere) {
      return 'Masuk menggunakan akun Shop Sphere (shopUid). Akses MatrixSphere '
          'memerlukan binding matrixEmployeeId yang aktif.';
    }
    return 'Masuk menggunakan akun Shop Sphere (shopUid) yang terdaftar untuk '
        'mengakses $_resolvedPortalLabel.';
  }

  String get _resolvedSessionHint {
    final baseHint = (widget.activeSessionHint != null &&
            widget.activeSessionHint!.trim().isNotEmpty)
        ? widget.activeSessionHint!.trim()
        : (widget.appSource == MatrixAppSource.matrixSphere
              ? 'Identitas Shop Sphere (shopUid) • MatrixSessionAuth'
              : 'Identitas Terpadu $_resolvedPortalLabel • Shop Sphere (shopUid)');

    if (_isInitializingGuest) {
      return '$baseHint • Menyiapkan sesi tamu...';
    }
    if (_guestUid != null && _guestUid!.isNotEmpty) {
      final shortUid = _guestUid!.length > 6
          ? '${_guestUid!.substring(0, 6)}...'
          : _guestUid!;
      return '$baseHint • Sesi tamu aktif ($shortUid)';
    }
    return baseHint;
  }

  Future<void> _handleOption(
    BuildContext context,
    LoginOptionType option,
  ) async {
    if (_isLoading) return;

    switch (option) {
      case LoginOptionType.emailPassword:
        final result = await context.push(AppRoutes.login);
        if (!context.mounted) return;
        await _finalizeLoginFlow(loginMethod: 'emailPassword', result: result);

      case LoginOptionType.google:
        await _handleGoogleLogin();

      case LoginOptionType.otp:
        final result = await context.push('${AppRoutes.login}?method=phone');
        if (!context.mounted) return;
        await _finalizeLoginFlow(loginMethod: 'phoneOtp', result: result);

      case LoginOptionType.biometric:
        await _handleBiometricLogin();

      case LoginOptionType.sso:
        await _handleSsoLogin();
    }
  }

  Future<void> _handleGoogleLogin() async {
    setState(() {
      _isLoading = true;
      _selectedOption = LoginOptionType.google;
    });

    try {
      final user = await _authService.signInWithGoogle();
      if (!mounted) return;
      await _bindAndVerifyShopUid(
        shopUid: user.uid,
        email: user.email,
        loginMethod: 'google',
      );
    } on AuthCancelledException {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedOption = null;
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedOption = null;
        });
      }
      _showMessage(
        e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Gagal masuk dengan Google (${e.code}).',
        isError: true,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedOption = null;
        });
      }
      _showMessage('Gagal masuk dengan Google: $e', isError: true);
    }
  }

  Future<void> _handleBiometricLogin() async {
    _showMessage('Autentikasi biometrik belum diaktifkan pada perangkat ini.');
  }

  Future<void> _handleSsoLogin() async {
    _showMessage('SSO belum dikonfigurasi untuk $_resolvedPortalLabel.');
  }

  Future<void> _finalizeLoginFlow({
    required String loginMethod,
    Object? result,
  }) async {
    String? shopUid;
    String? email;

    if (result is Map) {
      shopUid = result['shopUid']?.toString().trim();
      email = result['email']?.toString().trim();
    } else if (result is String && result.trim().isNotEmpty) {
      shopUid = result.trim();
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    shopUid = (shopUid != null && shopUid.isNotEmpty)
        ? shopUid
        : currentUser?.uid;
    email = (email != null && email.isNotEmpty) ? email : currentUser?.email;

    if (shopUid == null || shopUid.isEmpty) {
      return;
    }

    await _bindAndVerifyShopUid(
      shopUid: shopUid,
      email: email,
      loginMethod: loginMethod,
    );
  }

  Future<void> _bindAndVerifyShopUid({
    required String shopUid,
    required String loginMethod,
    String? email,
  }) async {
    setState(() => _isLoading = true);

    try {
      final userMap = await UnifiedService.instance.readUserByShopUid(shopUid);
      final bindings = ShopSphereBindings.fromMap(
        shopUid: shopUid,
        userMap: userMap,
      );
      await UnifiedService.instance.recordLog(
        app: widget.appSource,
        level: TelemetryLogLevel.info,
        message: 'Bind identitas shopUid berhasil',
        extra: <String, dynamic>{
          'app': widget.appSource.key,
          'shopUid': bindings.shopUid,
          'hasShopId': bindings.shopId != null,
          'hasSellerEmployeeId': bindings.sellerEmployeeId != null,
          'hasMatrixEmployeeId': bindings.matrixEmployeeId != null,
        },
      );

      final currentUser = FirebaseAuth.instance.currentUser;
      final validator = widget.onValidateAccess;
      if (validator != null && currentUser != null) {
        final guardResult = await validator(currentUser);
        if (!guardResult.isAllowed) {
          if (guardResult.signOutOnReject) {
            await FirebaseAuth.instance.signOut();
            matrixSessionAuth.signOutSession();
          }
          final message = guardResult.rejectMessage ??
              'Akses $_resolvedPortalLabel ditolak.';
          final actionLabel = guardResult.actionLabel?.trim();
          final actionRoute = guardResult.actionRoute?.trim();
          final redirectRoute = guardResult.redirectToRoute?.trim();
          if (mounted) {
            final router = GoRouter.of(context);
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
            if (redirectRoute != null && redirectRoute.isNotEmpty) {
              context.go(redirectRoute);
            }
          }
          return;
        }
      }

      matrixSessionAuth.bindIdentity(
        shopUid: bindings.shopUid,
        email: email ?? bindings.email ?? currentUser?.email,
        loginMethod: loginMethod,
        shopId: bindings.shopId,
        sellerEmployeeId: bindings.sellerEmployeeId,
        matrixEmployeeId: bindings.matrixEmployeeId,
      );

      if (!mounted) return;
      context.go(widget.successRoute);
    } catch (e) {
      _showMessage(
        'Gagal memuat bindings akun ($loginMethod): $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final bool isShopSphere = widget.appSource == MatrixAppSource.shopSphere;
    final String? resolvedForgotRoute =
        (widget.forgotPasswordRoute?.trim().isNotEmpty == true)
            ? widget.forgotPasswordRoute!.trim()
            : (isShopSphere ? AppRoutes.forgotPassword : null);
    final String? resolvedRegisterRoute =
        (widget.userRegisterRoute?.trim().isNotEmpty == true)
            ? widget.userRegisterRoute!.trim()
            : (isShopSphere ? AppRoutes.userRegistration : null);
    final String resolvedGuestRoute =
        (widget.guestRoute?.trim().isNotEmpty == true)
            ? widget.guestRoute!.trim()
            : AppRoutes.guestUser;

    return Scaffold(
      appBar: LoginOptionAppBar(
        onHelp: () {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Bantuan Masuk'),
              content: Text(_resolvedHelpText),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        },
      ),
      body: LoginOptionBody(
        appSource: widget.appSource,
        appName: _resolvedPortalLabel,
        activeSessionHint: _resolvedSessionHint,
        isLoading: _isLoading,
        selectedOption: _selectedOption,
        showBiometric: true,
        isBiometricAvailable: true,
        onSelectOption: (option) => _handleOption(context, option),
        onContinueAsGuest: () => context.push(resolvedGuestRoute),
        onForgotPassword: resolvedForgotRoute != null
            ? () => context.push(resolvedForgotRoute)
            : null,
        onRegister: resolvedRegisterRoute != null
            ? () => context.push(resolvedRegisterRoute)
            : null,
      ),
    );
  }
}
