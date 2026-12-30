import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/navigations/app_router.dart'
    show setShopRegistrationInProgress;

import 'data/guest_user_data.dart';
import 'widgets/guest_user_appbar.dart';
import 'widgets/guest_user_body.dart';

/// Halaman autentikasi tamu (`signInAnonymously`) agar user baru memiliki
/// sesi Firebase Auth aktif sebelum menulis profil awal / telemetri ke RTDB.
class GuestUserScreen extends StatefulWidget {
  final String usersPath;
  final MatrixAppSource appSource;
  final VoidCallback? onGuestReady;
  final VoidCallback? onOpenRegistration;
  final VoidCallback? onBackToLogin;

  const GuestUserScreen({
    super.key,
    this.usersPath = 'users',
    this.appSource = MatrixAppSource.shopSphere,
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
    setShopRegistrationInProgress(true);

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

      final resolvedName = _nameController.text.trim().isNotEmpty
          ? _nameController.text.trim()
          : 'Tamu Shop Sphere';
      final phone = _phoneController.text.trim();

      if (user.displayName == null || user.displayName!.trim().isEmpty) {
        await user.updateDisplayName(resolvedName);
      }

      final payload = GuestUserPayload(
        uid: user.uid,
        displayName: resolvedName,
        phoneNumber: phone.isNotEmpty ? phone : null,
        createdAtIso: DateTime.now().toIso8601String(),
      );

      await rtdbService.updateData(
        '${widget.usersPath}/${user.uid}',
        payload.toRtdbMap(),
      );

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
        message: 'Login tamu anonim berhasil (${user.uid})',
      );

      if (!mounted) return;
      if (widget.onGuestReady != null) {
        widget.onGuestReady!();
      } else {
        context.go(AppRoutes.home);
      }
    } catch (e, st) {
      if (createdAnonymousUser != null) {
        try {
          await _unifiedService.recordLog(
            app: widget.appSource,
            level: TelemetryLogLevel.error,
            message: 'Gagal menulis profil tamu RTDB (${createdAnonymousUser.uid})',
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
      setShopRegistrationInProgress(false);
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
    context.push(AppRoutes.userRegistration);
  }

  void _handleBackToLogin() {
    if (widget.onBackToLogin != null) {
      widget.onBackToLogin!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutes.loginOption);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GuestUserAppBar(onBack: _handleBackToLogin),
      body: GuestUserBody(
        formKey: _formKey,
        nameController: _nameController,
        phoneController: _phoneController,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onSubmitGuest: () => unawaited(_signInAsGuest()),
        onOpenRegistration: _handleOpenRegistration,
        onBackToLogin: _handleBackToLogin,
      ),
    );
  }
}
