import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shop_sphere/navigations/app_router.dart'
    show confirmShopGuestAccess, setShopRegistrationInProgress;

import 'data/registration_data.dart';
import '../verifications/verification_screen.dart';
import 'widgets/registration_appbar.dart';
import 'widgets/registration_body.dart';

class RegistrationScreen extends StatefulWidget {
  final String usersPath;
  final MatrixAppSource appSource;
  final VoidCallback? onRegistrationSuccess;
  final VoidCallback? onBackToLogin;

  const RegistrationScreen({
    super.key,
    this.usersPath = 'users',
    this.appSource = MatrixAppSource.shopSphere,
    this.onRegistrationSuccess,
    this.onBackToLogin,
  });

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = true;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute(AppRoutes.userRegistration);
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'user_registration_screen',
            screenClass: 'RegistrationScreen',
          )
          .catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _logEvent(String eventName, [Map<String, Object?>? params]) {
    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: eventName,
            route: AppRoutes.userRegistration,
            params: params ?? const <String, Object?>{},
          )
          .catchError((_) {}),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(
      context,
      message,
      isError: isError,
      isSuccess: !isError,
    );
  }

  Future<void> _bindUserTelemetry(String uid) async {
    await _unifiedService.bindUser(uid, app: widget.appSource);
    await _unifiedService.setUserContext(
      appKey: widget.appSource.key,
      appLabel: widget.appSource.label,
      uid: uid,
      role: 'buyer',
    );
  }

  Future<bool> _isUsernameAvailable(
    String usernameLower, {
    String? currentUid,
  }) async {
    final snap = await FirebaseDatabase.instance
        .ref('usernames/$usernameLower')
        .get();
    if (!snap.exists || snap.value == null) return true;
    final val = snap.value;
    final ownerUid = val is Map
        ? val['uid']?.toString().trim()
        : val.toString().trim();
    return ownerUid == null || ownerUid.isEmpty || ownerUid == currentUid;
  }

  Future<void> _syncUserProfileToRtdb(
    User user, {
    required String displayName,
    required String usernameLower,
    String? phoneNumber,
    bool linkedFromAnonymous = false,
  }) async {
    final userPath = '${widget.usersPath}/${user.uid}';
    final payload = UserRegistrationPayload(
      uid: user.uid,
      email: user.email ?? '',
      username: usernameLower,
      displayName: displayName,
      phoneNumber: phoneNumber,
      createdAtIso: DateTime.now().toIso8601String(),
    );

    final payloadMap = <String, Object?>{
      ...payload.toRtdbMap(),
      'isAnonymous': false,
    };

    if (linkedFromAnonymous) {
      final existingUser = await rtdbService.getMap(userPath);
      if (existingUser != null && existingUser.isNotEmpty) {
        // Jangan kirim ulang field yang terkunci `!data.exists()` di rules
        // atau field status/akses existing agar upgrade tamu -> email tidak
        // ditolak Permission denied oleh RTDB.
        const preserveIfExistsKeys = <String>[
          'role',
          'status',
          'isSellerStaff',
          'isMatrixMember',
          'hasShopAccount',
          'isShopMember',
          'isActive',
          'createdAt',
          'joinedAt',
        ];
        for (final key in preserveIfExistsKeys) {
          if (existingUser.containsKey(key)) {
            payloadMap.remove(key);
          }
        }
      }
    }

    await rtdbService.updateData(userPath, payloadMap);
    await FirebaseDatabase.instance
        .ref('usernames/$usernameLower')
        .set(<String, Object?>{
          'uid': user.uid,
          'username': usernameLower,
          if ((user.email ?? '').trim().isNotEmpty)
            'email': user.email!.trim().toLowerCase(),
          'updatedAt': ServerValue.timestamp,
        });
  }

  Future<void> _recordRegistrationError(
    Object error,
    StackTrace stackTrace,
    String message, {
    required String eventName,
  }) async {
    debugPrint('[REGISTRATION_ERROR] $message: $error\n$stackTrace');
    _logEvent(eventName, <String, Object?>{'error': error.toString()});
    try {
      await _unifiedService.recordLog(
        app: widget.appSource,
        level: TelemetryLogLevel.error,
        message: message,
        error: error,
        stackTrace: stackTrace,
      );
      await _unifiedService.recordCrash(
        app: widget.appSource,
        error: error,
        stackTrace: stackTrace,
        reason: 'RegistrationScreen._handleRegistration',
        fatal: false,
      );
    } catch (_) {}
  }

  Future<bool> _handleRegistration() async {
    final fullName = _nameController.text.trim();
    final usernameLower = RegistrationData.normalizeUsername(
      _usernameController.text,
    );
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    final auth = FirebaseAuth.instance;
    final existingAnonymousUser =
        (auth.currentUser != null && auth.currentUser!.isAnonymous)
            ? auth.currentUser
            : null;

    // Pastikan username belum digunakan UID lain sebelum membuat akun Auth.
    final available = await _isUsernameAvailable(
      usernameLower,
      currentUid: existingAnonymousUser?.uid,
    );
    if (!available) {
      _logEvent(
        '${widget.appSource.key}_registration_validation_failed',
        const <String, Object?>{'reason': 'username_taken'},
      );
      _showSnackBar(
        'Username @$usernameLower sudah digunakan. Pilih username lain.',
        isError: true,
      );
      return false;
    }

    setShopRegistrationInProgress(true);
    User? createdUser;
    bool linkedFromAnonymous = false;

    try {
      final UserCredential credential;
      if (existingAnonymousUser != null) {
        credential = await existingAnonymousUser.linkWithCredential(
          EmailAuthProvider.credential(email: email, password: password),
        );
        linkedFromAnonymous = true;
      } else {
        credential = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      final user = credential.user ?? auth.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'null-user',
          message: 'Gagal membuat akun pengguna.',
        );
      }
      if (!linkedFromAnonymous) {
        createdUser = user;
      }

      // Pastikan token Auth segar sudah terpasang sebelum menulis ke RTDB.
      await user.getIdToken(true);
      await _bindUserTelemetry(user.uid);
      await user.updateDisplayName(fullName);
      await _syncUserProfileToRtdb(
        user,
        displayName: fullName,
        usernameLower: usernameLower,
        phoneNumber: phone,
        linkedFromAnonymous: linkedFromAnonymous,
      );
      try {
        await user.reload();
      } catch (_) {}
      final refreshedUser = auth.currentUser ?? user;
      await matrixSessionAuth.syncWithFirebaseAuth(auth: auth);
      final isAllowed = await confirmShopGuestAccess(refreshedUser.uid);

      _logEvent(
        '${widget.appSource.key}_registration_success',
        <String, Object?>{
          'uid': refreshedUser.uid,
          'has_phone': phone.isNotEmpty,
          'linked_from_anonymous': linkedFromAnonymous,
          'access_confirmed': isAllowed,
        },
      );
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message: linkedFromAnonymous
                  ? 'Upgrade akun tamu ke email berhasil (${refreshedUser.uid})'
                  : 'Registrasi akun Shop Sphere berhasil (${refreshedUser.uid})',
            )
            .catchError((_) {}),
      );

      setShopRegistrationInProgress(false);
      if (!mounted) return true;

      if (widget.onRegistrationSuccess != null) {
        _showSnackBar('Akun Shop Sphere berhasil dibuat.');
        widget.onRegistrationSuccess!();
      } else if (isAllowed) {
        if (!refreshedUser.emailVerified) {
          try {
            await refreshedUser.sendEmailVerification();
          } catch (_) {}
          if (!mounted) return true;
          _showSnackBar(
            'Akun berhasil dibuat. Silakan verifikasi email atau tautkan Google.',
          );
          await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => VerificationScreen(
                targetContact: refreshedUser.email ?? email,
                method: VerificationMethod.emailLink,
                autoSendEmail: false,
                allowLinkGoogle: true,
                onVerified: () => AppNavigation.goToHome(context),
              ),
            ),
          );
        } else {
          _showSnackBar('Akun Shop Sphere berhasil dibuat.');
          AppNavigation.goToHome(context);
        }
      } else {
        _showSnackBar(
          'Akun berhasil dibuat, namun verifikasi akses belum selesai. Silakan masuk kembali.',
          isError: true,
        );
        AppNavigation.goToLogin(context);
      }
      return true;
    } catch (e, st) {
      if (createdUser == null) {
        rethrow;
      }

      // Catat telemetri SEBELUM user.delete() agar auth != null masih terpenuhi.
      await _recordRegistrationError(
        e,
        st,
        'Registrasi RTDB gagal untuk UID ${createdUser.uid}',
        eventName: '${widget.appSource.key}_registration_rtdb_error',
      );

      // Hapus index username & user Auth yang baru dibuat agar tidak meninggalkan akun yatim.
      try {
        await FirebaseDatabase.instance
            .ref('usernames/$usernameLower')
            .remove();
      } catch (_) {}
      try {
        await createdUser.delete();
      } catch (_) {
        try {
          await auth.signOut();
        } catch (_) {}
      }

      if (mounted) {
        _showSnackBar('Gagal mendaftarkan akun: $e', isError: true);
      }
      return false;
    } finally {
      setShopRegistrationInProgress(false);
    }
  }

  void _handleBackToLogin() {
    _logEvent('${widget.appSource.key}_registration_back_to_login');
    if (widget.onBackToLogin != null) {
      widget.onBackToLogin!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    } else {
      AppNavigation.pushToLogin(context);
    }
  }

  Future<void> _submitRegistration() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      _logEvent(
        '${widget.appSource.key}_registration_validation_failed',
        const <String, Object?>{'reason': 'invalid_form'},
      );
      return;
    }

    if (!_agreedToTerms) {
      _logEvent(
        '${widget.appSource.key}_registration_validation_failed',
        const <String, Object?>{'reason': 'terms_not_accepted'},
      );
      _showSnackBar(
        'Silakan setujui syarat & ketentuan penggunaan terlebih dahulu.',
        isError: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    _logEvent('${widget.appSource.key}_registration_started');

    try {
      await _handleRegistration();
    } on FirebaseAuthException catch (e, st) {
      _logEvent(
        '${widget.appSource.key}_registration_failed',
        <String, Object?>{'code': e.code},
      );
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.warning,
              message: 'Registrasi akun Shop Sphere gagal: ${e.code}',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      _showSnackBar(
        'Terjadi kesalahan saat mendaftar: ${e.message ?? e.code}',
        isError: true,
      );
    } catch (e, st) {
      _logEvent('${widget.appSource.key}_registration_error', <String, Object?>{
        'error': e.toString(),
      });
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.error,
              message: 'Registrasi akun Shop Sphere gagal',
              error: e,
              stackTrace: st,
            )
            .then(
              (_) => _unifiedService.recordCrash(
                app: widget.appSource,
                error: e,
                stackTrace: st,
                reason: 'RegistrationScreen._submitRegistration',
                fatal: false,
              ),
            )
            .catchError((_) {}),
      );
      _showSnackBar('Gagal mendaftarkan akun: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: RegistrationAppBar(onBack: _handleBackToLogin),
      body: RegistrationBody(
        formKey: _formKey,
        nameController: _nameController,
        usernameController: _usernameController,
        emailController: _emailController,
        phoneController: _phoneController,
        passwordController: _passwordController,
        confirmPasswordController: _confirmPasswordController,
        isLoading: _isLoading,
        obscurePassword: _obscurePassword,
        obscureConfirmPassword: _obscureConfirmPassword,
        agreedToTerms: _agreedToTerms,
        onTogglePassword: () =>
            setState(() => _obscurePassword = !_obscurePassword),
        onToggleConfirmPassword: () =>
            setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
        onAgreedToTermsChanged: (val) => setState(() => _agreedToTerms = val),
        onSubmit: () => unawaited(_submitRegistration()),
        onBackToLogin: _handleBackToLogin,
      ),
    );
  }
}
