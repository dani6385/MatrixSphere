// D:/matrixsphere/lib/presentations/auth/login/login_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/login_appbar.dart';
import 'widgets/login_body.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final LoginPortalConfig portal;
  final MatrixAppSource appSource;
  final bool lockPortal;

  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.portal = MatrixLoginPortals.matrixSphere,
    this.appSource = MatrixAppSource.matrixSphere,
    this.lockPortal = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late LoginPortalConfig _activePortal;
  late MatrixAppSource _activeAppSource;
  late final PortalAuthController _authController;

  bool get _isPortalLocked => widget.lockPortal || MatrixLoginPortals.isLocked;

  @override
  void initState() {
    super.initState();
    _activePortal = _resolveInitialPortal(widget.portal);
    _activeAppSource = _resolveAppSourceForPortal(
      _activePortal,
      widget.appSource,
    );
    _authController = PortalAuthController(
      portal: _activePortal,
      appSource: _activeAppSource,
    );
  }

  LoginPortalConfig _resolveInitialPortal(LoginPortalConfig requested) {
    if (MatrixLoginPortals.isLocked) {
      return MatrixLoginPortals.lockedPortal!;
    }
    return requested;
  }

  @override
  void dispose() {
    _authController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextPortal = _resolveInitialPortal(widget.portal);
    final nextAppSource = _resolveAppSourceForPortal(
      nextPortal,
      widget.appSource,
    );

    if (oldWidget.portal.key != nextPortal.key ||
        oldWidget.appSource.key != nextAppSource.key ||
        oldWidget.lockPortal != widget.lockPortal) {
      _activePortal = nextPortal;
      _activeAppSource = nextAppSource;
      _authController.updatePortal(
        portal: _activePortal,
        appSource: _activeAppSource,
      );
    }
  }

  MatrixAppSource _resolveAppSourceForPortal(
    LoginPortalConfig portal,
    MatrixAppSource fallback,
  ) {
    switch (portal.key) {
      case 'shop_sphere':
        return MatrixAppSource.shopSphere;
      case 'seller_sphere':
        return MatrixAppSource.sellerSphere;
      case 'client_connect':
        return MatrixAppSource.clientConnect;
      case 'admin_mikrotik':
        return MatrixAppSource.adminMikrotik;
      case 'matrix_sphere':
        return MatrixAppSource.matrixSphere;
      default:
        return fallback;
    }
  }

  Future<void> _openPortalPickerSheet() async {
    if (_isPortalLocked || _authController.isLoading || !mounted) return;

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
                for (final portal in [
                  MatrixLoginPortals.matrixSphere,
                  MatrixLoginPortals.shopSphere,
                  MatrixLoginPortals.sellerSphere,
                  MatrixLoginPortals.clientConnect,
                  MatrixLoginPortals.adminMikrotik,
                ]) ...[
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

    final nextAppSource = _resolveAppSourceForPortal(
      selectedPortal,
      widget.appSource,
    );

    setState(() {
      _activePortal = selectedPortal;
      _activeAppSource = nextAppSource;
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

    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
    } else {
      context.go(_activePortal.initialRoute);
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
            onSwitchPortal: _isPortalLocked ? null : _openPortalPickerSheet,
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
