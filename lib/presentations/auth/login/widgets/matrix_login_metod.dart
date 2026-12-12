import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
//import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

class MatrixLoginMethod {
  final BuildContext context;
  final FirebaseAuth auth;
  final GlobalKey<FormState> formKey;
  final TextEditingController identifierController;
  final TextEditingController passwordController;
  final bool Function() isMounted;
  final void Function(bool loading) onLoadingChanged;
  final void Function(String message, {bool isError}) onShowMessage;
  final void Function(UserCredential? credential) onLoginSuccess;
  final Future<void> Function(BuildContext ctx, String uid)?
  onNavigateToRegistration;

  const MatrixLoginMethod({
    required this.context,
    required this.auth,
    required this.formKey,
    required this.identifierController,
    required this.passwordController,
    required this.isMounted,
    required this.onLoadingChanged,
    required this.onShowMessage,
    required this.onLoginSuccess,
    required this.onNavigateToRegistration,
  });

  Future<void> saveCrashReport({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
  }) async {
    try {
      await crashReportRtdbService.saveReport(
        appKey: 'matrix_sphere',
        appTitle: 'Matrix Sphere',
        packageName: 'com.matrix.sphere',
        reason: reason,
        message: error.toString(),
        stackTrace: stackTrace,
        fatal: fatal,
      );
    } catch (_) {}
  }

  Future<bool> _ensureMatrixMember(User user) async {
    try {
      final profile = await rtdbService.getMap('users/${user.uid}');
      final roles = profile?['roles'] is Map
          ? Map<String, dynamic>.from(profile!['roles'] as Map)
          : const <String, dynamic>{};

      final bool isBlocked =
          profile?['isMatrixBlocked'] == true ||
          roles['isMatrixBlocked'] == true;
      final bool isAdmin = roles['isAdmin'] == true;
      final bool isMember =
          roles['isMatrixMember'] == true || profile?['isMatrixMember'] == true;

      if (isBlocked || (!isMember && !isAdmin)) {
        await auth.signOut();
        if (isMounted()) {
          onShowMessage('Anda bukan anggota Matrix.', isError: true);
        }
        return false;
      }
      return true;
    } on FirebaseException catch (e) {
      await auth.signOut();
      if (!isMounted()) return false;
      if (e.code == 'permission-denied') {
        onShowMessage(
          'Anda bukan anggota Matrix atau akses data ditolak.',
          isError: true,
        );
      } else {
        onShowMessage(
          e.message ?? 'Gagal memverifikasi keanggotaan Matrix.',
          isError: true,
        );
      }
      return false;
    }
  }

  Future<void> loginWithEmailOrUsername() async {
    if (!formKey.currentState!.validate()) return;

    onLoadingChanged(true);
    await crashlyticsService.log(
      'MatrixLoginScreen: mulai login email/username',
    );
    try {
      final String input = identifierController.text.trim();
      String emailToUse = input;

      if (!input.contains('@')) {
        final String normalizedUsername = input.toLowerCase();
        final Map<String, dynamic>? usernameEntry = await rtdbService.getMap(
          'usernames/$normalizedUsername',
        );

        if (usernameEntry == null || usernameEntry.isEmpty) {
          throw FirebaseAuthException(
            code: 'user-not-found',
            message: 'Username tidak ditemukan.',
          );
        }

        final resolvedEmail = usernameEntry['email']?.toString().trim();
        if (resolvedEmail == null || resolvedEmail.isEmpty) {
          throw FirebaseAuthException(
            code: 'invalid-email',
            message: 'Email pada akun username ini belum terdaftar.',
          );
        }
        emailToUse = resolvedEmail;
      }

      final credential = await auth.signInWithEmailAndPassword(
        email: emailToUse,
        password: passwordController.text,
      );

      final user = credential.user;
      final allowed = await _ensureMatrixMember(user!);
      if (!allowed) return;
      final String effectiveEmail = (user.email ?? emailToUse).trim();
      await rtdbService.upsertUserProfile(user.uid, {
        'email': user.email ?? emailToUse,
        'lastLoginAt': ServerValue.timestamp,
      });
      final profile = await rtdbService.getMap('users/${user.uid}');
      final String savedUsername = (profile?['username'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (savedUsername.isNotEmpty && effectiveEmail.isNotEmpty) {
        await rtdbService.upsertUserProfile('usernames/$savedUsername', {
          'email': effectiveEmail,
          'uid': user.uid,
        });
      }

      onLoginSuccess(credential);
    } on FirebaseAuthException catch (e, stack) {
      await AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.matrixSphere,
        level: TelemetryLogLevel.warning,
        message: 'Auth gagal: ${e.code}',
        error: e,
        stackTrace: stack,
        extra: {'code': e.code},
      );
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'matrix_login_email_username_auth_exception',
      );
      await saveCrashReport(
        reason: 'matrix_login_email_username_auth_exception',
        error: e,
        stackTrace: stack,
      );

      if (!isMounted() || !context.mounted) return;
      if (e.code == 'user-not-found') {
        onShowMessage(
          'Akun belum terdaftar. Mengarahkan ke halaman registrasi...',
          isError: false,
        );
        if (onNavigateToRegistration != null) {
          await onNavigateToRegistration!(context, '');
        }
        return;
      }

      onShowMessage(e.message ?? 'Gagal login.', isError: true);
    } catch (e, stack) {
      await AppTelemetryService.instance.recordCrash(
        app: MatrixAppSource.matrixSphere,
        error: e,
        stackTrace: stack,
        reason: 'MatrixLoginScreen._loginWithEmailOrUsername',
        fatal: false,
      );
      await saveCrashReport(
        reason: 'matrix_login_email_username_unexpected_error',
        error: e,
        stackTrace: stack,
      );
      await rtdbService.logAppError(
        source: 'MatrixLoginScreen._loginWithEmailOrUsername',
        error: e,
        stackTrace: stack,
      );
      onShowMessage('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (isMounted()) onLoadingChanged(false);
    }
  }

  void showPhoneLoginPopup() {
    final phoneController = TextEditingController(text: '+62');
    final otpController = TextEditingController();
    String? verificationId;
    bool codeSent = false;
    bool dialogLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> sendOtp() async {
              final phone = phoneController.text.trim();
              if (phone.length < 10) {
                onShowMessage(
                  'Masukkan nomor HP yang valid (contoh: +62812...)',
                  isError: true,
                );
                return;
              }
              setDialogState(() => dialogLoading = true);

              await auth.verifyPhoneNumber(
                phoneNumber: phone,
                verificationCompleted: (PhoneAuthCredential credential) async {
                  final userCred = await auth.signInWithCredential(credential);
                  if (ctx.mounted) Navigator.pop(ctx);
                  onLoginSuccess(userCred);
                },
                verificationFailed: (FirebaseAuthException e) {
                  setDialogState(() => dialogLoading = false);
                  onShowMessage(
                    e.message ?? 'Verifikasi nomor gagal.',
                    isError: true,
                  );
                },
                codeSent: (String verId, int? resendToken) {
                  setDialogState(() {
                    verificationId = verId;
                    codeSent = true;
                    dialogLoading = false;
                  });
                },
                codeAutoRetrievalTimeout: (String verId) {
                  verificationId = verId;
                },
              );
            }

            Future<void> verifyOtp() async {
              if (verificationId == null ||
                  otpController.text.trim().length < 6) {
                onShowMessage('Masukkan 6 digit kode OTP.', isError: true);
                return;
              }
              setDialogState(() => dialogLoading = true);
              try {
                final credential = PhoneAuthProvider.credential(
                  verificationId: verificationId!,
                  smsCode: otpController.text.trim(),
                );
                final userCred = await auth.signInWithCredential(credential);
                if (ctx.mounted) Navigator.pop(ctx);
                onLoginSuccess(userCred);
              } on FirebaseAuthException catch (e) {
                setDialogState(() => dialogLoading = false);
                onShowMessage(e.message ?? 'Kode OTP salah.', isError: true);
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Login Nomor Telepon'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    enabled: !codeSent && !dialogLoading,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP (Format Internasional)',
                      hintText: '+628123456789',
                      prefixIcon: Icon(Icons.phone_android),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (codeSent) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      enabled: !dialogLoading,
                      decoration: const InputDecoration(
                        labelText: 'Kode OTP 6 Digit',
                        prefixIcon: Icon(Icons.lock_clock),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: dialogLoading ? null : () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: dialogLoading
                      ? null
                      : (codeSent ? verifyOtp : sendOtp),
                  child: dialogLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(codeSent ? 'Verifikasi OTP' : 'Kirim Kode'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> loginWithGoogle() async {
    onLoadingChanged(true);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();

      final GoogleSignInAccount googleUser = await googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null || !isMounted()) return;

      final existingProfile = await rtdbService.getMap('users/${user.uid}');
      final bool isRegisteredInRtdb =
          existingProfile != null && existingProfile.isNotEmpty;

      if (!isMounted()) return;
      if (!isRegisteredInRtdb) {
        unawaited(crashlyticsService.setUserIdentifier(user.uid));
        unawaited(crashlyticsService.setCustomKey('app_name', 'matrix_sphere'));
        unawaited(
          crashlyticsService.log(
            'MatrixLoginScreen: akun Google (${user.uid}) belum ada di RTDB, arahkan ke registrasi',
          ),
        );
        /*await AppNavigation.pushToUserRegistration(
          context,
          targetUid: user.uid,
        );*/
        return;
      }

      onLoginSuccess(userCredential);
    } on GoogleSignInException catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'matrix_login_google_failed',
      );
      await saveCrashReport(
        reason: 'matrix_login_google_failed',
        error: e,
        stackTrace: stack,
      );
      if (e.code != GoogleSignInExceptionCode.canceled) {
        onShowMessage(
          'Google Sign-In gagal: ${e.description ?? e.code.name}',
          isError: true,
        );
      }
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'matrix_login_google_failed',
      );
      await saveCrashReport(
        reason: 'matrix_login_google_failed',
        error: e,
        stackTrace: stack,
      );
      onShowMessage('Google Sign-In gagal: $e', isError: true);
    } finally {
      if (isMounted()) onLoadingChanged(false);
    }
  }

  Future<void> loginWithFacebook() async {
    onLoadingChanged(true);
    try {
      final LoginResult result = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );

      if (result.status == LoginStatus.success && result.accessToken != null) {
        final OAuthCredential credential = FacebookAuthProvider.credential(
          result.accessToken!.tokenString,
        );
        final userCredential = await auth.signInWithCredential(credential);
        onLoginSuccess(userCredential);
      } else if (result.status == LoginStatus.cancelled) {
        // Dibatalkan user
      } else {
        onShowMessage('Facebook Login gagal: ${result.message}', isError: true);
      }
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'matrix_login_facebook_failed',
      );
      await saveCrashReport(
        reason: 'matrix_login_facebook_failed',
        error: e,
        stackTrace: stack,
      );
      onShowMessage('Facebook Sign-In error: $e', isError: true);
    } finally {
      if (isMounted()) onLoadingChanged(false);
    }
  }

  Future<void> loginWithCustomProvider(String providerName) async {
    onLoadingChanged(true);
    try {
      await Future.delayed(const Duration(milliseconds: 800));
      onShowMessage(
        'Menghubungkan ke $providerName OAuth / Backend Custom Token...',
      );
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'matrix_login_custom_token_failed',
      );
      await saveCrashReport(
        reason: 'matrix_login_custom_token_failed',
        error: e,
        stackTrace: stack,
      );
      onShowMessage('Gagal login dengan $providerName: $e', isError: true);
    } finally {
      if (isMounted()) onLoadingChanged(false);
    }
  }

  void showWhatsAppLoginPopup() {
    final waController = TextEditingController(text: '+62');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            FaIcon(FontAwesomeIcons.whatsapp, color: Color(0xFF25D366)),
            SizedBox(width: 10),
            Text('Login via WhatsApp'),
          ],
        ),
        content: TextField(
          controller: waController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Nomor WhatsApp',
            hintText: '+628123456789',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              loginWithCustomProvider('WhatsApp (${waController.text.trim()})');
            },
            child: const Text('Kirim OTP WA'),
          ),
        ],
      ),
    );
  }
}

class SocialLoginButton extends StatelessWidget {
  final String label;
  final FaIconData icon;
  final Color color;
  final VoidCallback? onTap;

  const SocialLoginButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 96,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
