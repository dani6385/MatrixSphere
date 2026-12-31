import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

import 'data/guest_user_data.dart';
import 'widgets/guest_user_appbar.dart';
import 'widgets/guest_user_body.dart';

/// Halaman autentikasi tamu (`signInAnonymously`) bersama untuk seluruh aplikasi
/// ekosistem Matrix Sphere agar user baru memiliki sesi Firebase Auth aktif
/// sebelum menulis profil awal / telemetri ke RTDB.
///
/// Pendaftaran email (`onOpenRegistration` / `registerRoute`) hanya diaktifkan
/// pada `MatrixAppSource.shopSphere`.
class GuestUserScreen extends StatefulWidget {
  final String usersPath;
  final MatrixAppSource appSource;
  final String? portalLabel;
  final String? registerRoute;
  final ValueChanged<bool>? onProgressChanged;
  final Future<void> Function(User user)? onGuestReady;
  final VoidCallback? onOpenRegistration;
  final VoidCallback? onBackToLogin;

  const GuestUserScreen({
    super.key,
    this.usersPath = 'users',
    this.appSource = MatrixAppSource.matrixSphere,
    this.portalLabel,
    this.registerRoute,
    this.onProgressChanged,
    this.onGuestReady,
    this.onOpenRegistration,
    this.onBackToLogin,
  });

  @override
  State<GuestUserScreen> createState() => _GuestUserScreenState();
}

class _GuestUserScreenState extends State<GuestUserScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  String get _resolvedPortalLabel =>
      (widget.portalLabel?.trim().isNotEmpty == true)
          ? widget.portalLabel!.trim()
          : widget.appSource.label;

  String? get _resolvedRegisterRoute {
    final custom = widget.registerRoute?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    if (widget.appSource == MatrixAppSource.shopSphere) {
      return AppRoutes.userRegistration;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute(GuestUserData.routePath);
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'guest_user_screen',
            screenClass: 'GuestUserScreen',
          )
          .catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _logEvent(String eventName, [Map<String, Object?>? params]) {
    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: eventName,
            route: GuestUserData.routePath,
            params: params ?? const <String, Object?>{},
          )
          .catchError((_) {}),
    );
  }

  Future<void> _signInAsGuest() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    widget.onProgressChanged?.call(true);

    User? createdAnonymousUser;
    try {
      final auth = FirebaseAuth.instance;
      User? user = auth.currentUser;

      if (user == null) {
        final credential = await auth.signInAnonymously();
        user = credential.user;
        createdAnonymousUser = user;
      }

      if (user == null) {
        throw StateError('Gagal membuat sesi anonim Firebase.');
      }

      // Pastikan token Auth segar sudah aktif sebelum menulis ke RTDB.
      await user.getIdToken(true);

      final userPath = '${widget.usersPath}/${user.uid}';
      final existingUser = await rtdbService.getMap(userPath);
      final resolvedName = _nameController.text.trim().isNotEmpty
          ? _nameController.text.trim()
          : 'Tamu $_resolvedPortalLabel';
      final phone = _phoneController.text.trim();

      if (user.displayName == null || user.displayName!.trim().isEmpty) {
        await user.updateDisplayName(resolvedName);
      }

      final payloadMap = GuestUserPayload(
        uid: user.uid,
        displayName: resolvedName,
        phoneNumber: phone.isNotEmpty ? phone : null,
        createdAtIso: DateTime.now().toIso8601String(),
      ).toRtdbMap();

      if (existingUser != null && existingUser.isNotEmpty) {
        // Hindari mengirim ulang field terkunci `!data.exists()` pada rules.
        const preserveKeys = <String>[
          'role',
          'roles',
          'status',
          'isSellerStaff',
          'isMatrixMember',
          'hasShopAccount',
          'isShopMember',
          'isActive',
          'createdAt',
          'joinedAt',
        ];
        for (final key in preserveKeys) {
          if (existingUser.containsKey(key)) {
            payloadMap.remove(key);
          }
        }
      }

      await rtdbService.updateData(userPath, payloadMap);

      await _unifiedService.bindUser(user.uid, app: widget.appSource);
      await _unifiedService.setUserContext(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        uid: user.uid,
        role: 'buyer',
      );
      _logEvent('${widget.appSource.key}_guest_signin_success', {
        'uid': user.uid,
        'is_anonymous': user.isAnonymous,
      });
      await _unifiedService.recordLog(
        app: widget.appSource,
        level: TelemetryLogLevel.info,
        message: 'Profil tamu anonim aktif (${user.uid})',
      );

      widget.onProgressChanged?.call(false);
      if (!mounted) return;
      if (widget.onGuestReady != null) {
        await widget.onGuestReady!(user);
      } else {
        AppNavigation.goToHome(context);
      }
    } catch (e, st) {
      if (createdAnonymousUser != null) {
        try {
          await _unifiedService.recordLog(
            app: widget.appSource,
            level: TelemetryLogLevel.error,
            message:
                'Gagal menulis profil tamu RTDB (${createdAnonymousUser.uid})',
            error: e,
            stackTrace: st,
          );
          await createdAnonymousUser.delete();
        } catch (_) {
          try {
            await FirebaseAuth.instance.signOut();
          } catch (_) {}
        }
      }
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal masuk sebagai tamu: $e';
      });
    } finally {
      widget.onProgressChanged?.call(false);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleOpenRegistration() {
    _logEvent('${widget.appSource.key}_guest_open_registration');
    if (widget.onOpenRegistration != null) {
      widget.onOpenRegistration!();
      return;
    }
    final route = _resolvedRegisterRoute;
    if (route != null) {
      context.push(route);
    }
  }

  void _handleBackToLogin() {
    if (widget.onBackToLogin != null) {
      widget.onBackToLogin!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      AppNavigation.pushLoginOption(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRegister =
        widget.onOpenRegistration != null || _resolvedRegisterRoute != null;

    return Scaffold(
      appBar: GuestUserAppBar(onBack: _handleBackToLogin),
      body: GuestUserBody(
        formKey: _formKey,
        nameController: _nameController,
        phoneController: _phoneController,
        portalLabel: _resolvedPortalLabel,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onSubmitGuest: () => unawaited(_signInAsGuest()),
        onOpenRegistration: canRegister ? _handleOpenRegistration : null,
        onBackToLogin: _handleBackToLogin,
      ),
    );
  }
}
