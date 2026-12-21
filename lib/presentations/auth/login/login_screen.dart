// D:/matrixsphere/lib/presentations/auth/login/login_screen.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:matrix_sphere/navigations/matrix_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final LoginPortalConfig portal;
  final MatrixAppSource appSource;

  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.portal = MatrixLoginPortals.matrixSphere,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final MatrixRoleGuard _roleGuard = MatrixRoleGuard(logger: logger);
  late LoginPortalConfig _activePortal;
  late MatrixAppSource _activeAppSource;
  late final PortalAuthController _authController;

  @override
  void initState() {
    super.initState();
    _activePortal = widget.portal;
    _activeAppSource = widget.appSource;
    _authController = PortalAuthController(
      portal: _activePortal,
      appSource: _activeAppSource,
    );

    matrixRejectMessageNotifier.addListener(_onRouterRejectMessage);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onRouterRejectMessage(),
    );
  }

  void _onRouterRejectMessage() {
    final msg = consumeMatrixRejectMessage();
    if (msg == null || msg.trim().isEmpty || !mounted) return;
    _authController.setExternalError(msg.trim());
  }

  @override
  void dispose() {
    matrixRejectMessageNotifier.removeListener(_onRouterRejectMessage);
    _authController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.portal.key != widget.portal.key ||
        oldWidget.appSource.key != widget.appSource.key) {
      _activePortal = widget.portal;
      _activeAppSource = widget.appSource;
      _authController.updatePortal(
        portal: _activePortal,
        appSource: _activeAppSource,
      );
    }
  }

  Future<void> _openPortalPickerSheet() async {
    if (_authController.isLoading || !mounted) return;

    final selectedPortal = await showModalBottomSheet<LoginPortalConfig>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colorScheme = theme.colorScheme;
        final currentPortal = _activePortal;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pilih Portal Login',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sesuaikan alur autentikasi dan route tujuan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                for (final portal in MatrixLoginPortals.all) ...[
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: portal.key == currentPortal.key
                        ? portal.accentColor.withValues(alpha: 0.12)
                        : null,
                    leading: CircleAvatar(
                      backgroundColor: portal.accentColor.withValues(
                        alpha: 0.16,
                      ),
                      foregroundColor: portal.accentColor,
                      child: Icon(portal.icon),
                    ),
                    title: Text(
                      portal.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      portal.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: portal.key == currentPortal.key
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: portal.accentColor,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(portal),
                  ),
                  const SizedBox(height: 4),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (selectedPortal == null || !mounted) return;

    setState(() {
      _activePortal = selectedPortal;
    });
    _authController.updatePortal(
      portal: _activePortal,
      appSource: _activeAppSource,
    );

    final uri = Uri(
      path: '/login',
      queryParameters: <String, String>{'portal': selectedPortal.key},
    );
    context.replace(uri.toString());
  }

  Future<void> _handleLogin(String identifier, String password) async {
    final User? user = await _authController.signInWithEmail(
      email: identifier,
      password: password,
    );
    if (user == null || !mounted) return;

    // Jika portal aktif adalah Matrix Sphere, jalankan guard MatrixRoleGuard.
    // Untuk portal lain (seperti Shop Sphere), evaluasi akses ditangani router/guard masing-masing.
    if (_activePortal.key == MatrixLoginPortals.matrixSphere.key) {
      final guardResult = await _roleGuard
          .evaluateMatrixAccess(signOutOnReject: true)
          .timeout(const Duration(seconds: 15));

      if (!guardResult.isAllowed) {
        if (!mounted) return;
        final rejectText = (guardResult.rejectMessage ?? '').trim().isNotEmpty
            ? guardResult.rejectMessage!.trim()
            : 'Maaf, Anda tidak terdaftar sebagai anggota Matrix Sphere.';
        _authController.setExternalError(rejectText);
        return;
      }
    }

    if (!mounted) return;
    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
    } else {
      AppNavigation.goToHome(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: LoginAppBar(
        title: 'Login ${_activePortal.label}',
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
      ),
      body: ListenableBuilder(
        listenable: _authController,
        builder: (context, _) {
          return LoginBody(
            portal: _activePortal,
            isLoading: _authController.isLoading,
            errorMessage: _authController.errorMessage,
            onDismissError: _authController.clearError,
            onSubmit: _handleLogin,
            onSwitchPortal: _openPortalPickerSheet,
            onOpenRoute: (route) {
              final uri = Uri(
                path: route,
                queryParameters: {'portal': _activePortal.key},
              );
              context.push(uri.toString());
            },
          );
        },
      ),
    );
  }
}