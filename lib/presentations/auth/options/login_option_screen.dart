// matrixsphere/lib/presentations/auth/options/login_option_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/auth/login/login_screen.dart'
    show LoginAccessResult;
import 'package:shared_services/shared_services.dart';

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
    this.onValidateAccess,
  });

  @override
  State<LoginOptionScreen> createState() => _LoginOptionScreenState();
}

class _LoginOptionScreenState extends State<LoginOptionScreen> {
  bool _isLoading = false;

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
    if (widget.activeSessionHint != null &&
        widget.activeSessionHint!.trim().isNotEmpty) {
      return widget.activeSessionHint!.trim();
    }
    if (widget.appSource == MatrixAppSource.matrixSphere) {
      return 'Identitas Shop Sphere (shopUid) • MatrixSessionAuth';
    }
    return 'Identitas Terpadu $_resolvedPortalLabel • Shop Sphere (shopUid)';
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

      case LoginOptionType.otp:
        final result = await context.push('/verification');
        if (!context.mounted) return;
        await _finalizeLoginFlow(loginMethod: 'otp', result: result);

      case LoginOptionType.biometric:
        await _handleBiometricLogin();

      case LoginOptionType.sso:
        await _handleSsoLogin();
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
      _showMessage('Gagal memuat bindings akun ($loginMethod): $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
        showBiometric: true,
        isBiometricAvailable: true,
        onSelectOption: (option) => _handleOption(context, option),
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
