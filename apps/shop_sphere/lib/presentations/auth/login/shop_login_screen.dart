import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/shared_services.dart';

class ShopLoginScreen extends StatefulWidget {
  final VoidCallback? onOpenLogin;
  final VoidCallback? onLogoutSuccess;
  final void Function(BuildContext context, UserCredential? credential)?
  onLoginSuccess;
  const ShopLoginScreen({
    super.key,
    this.onOpenLogin,
    this.onLogoutSuccess,
    this.onLoginSuccess,
  });

  @override
  State<ShopLoginScreen> createState() => _ShopLoginScreenState();
}

class _ShopLoginScreenState extends State<ShopLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController(); // Email atau Username
  final _passwordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    AppTelemetryService.instance.setCurrentRoute('/login');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onOpenLogin?.call();
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onLoginSuccess(UserCredential? credential) {
    final user = credential?.user;
    if (user == null || !mounted) return;
    unawaited(
      AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.info,
        message: 'Login berhasil pada ShopLoginScreen',
        extra: {
          'uid': user.uid,
          'provider': user.providerData.isNotEmpty
              ? user.providerData.first.providerId
              : 'unknown',
        },
      ),
    );
    unawaited(crashlyticsService.setUserIdentifier(user.uid));
    unawaited(crashlyticsService.setCustomKey('app_name', 'shop_sphere'));
    unawaited(
      crashlyticsService.log('ShopLoginScreen: login sukses (${user.uid})'),
    );

    _showMessage(
      'Selamat datang, ${user.displayName ?? user.email ?? user.phoneNumber ?? "User"}!',
    );
    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!.call(context, credential);
    } else {
      // Fallback otomatis ke home screen jika onLoginSuccess tidak dikirim dari route
      AppNavigation.goToHome(context);
    }
  }

  Future<void> _saveShopLoginCrashReport({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
  }) async {
    try {
      await crashReportRtdbService.saveReport(
        appKey: 'shop_sphere',
        appTitle: 'Shop Sphere',
        packageName: 'com.shop.sphere',
        reason: reason,
        message: error.toString(),
        stackTrace: stackTrace,
        fatal: fatal,
      );
    } catch (_) {
      // Hindari error sekunder jika pencatatan ke RTDB gagal
    }
  }

  // =========================================================================
  // 1. LOGIN USERNAME / EMAIL & PASSWORD
  // =========================================================================
  Future<void> _loginWithEmailOrUsername() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await crashlyticsService.log('ShopLoginScreen: mulai login email/username');
    try {
      String input = _identifierController.text.trim();
      String emailToUse = input;

      // Jika input tidak mengandung '@', cari email berdasarkan username di RTDB (/users)
      if (!input.contains('@')) {
        final matchedUsers = await rtdbService.getList<Map<String, dynamic>>(
          'users',
          orderByChild: 'username',
          equalTo: input.toLowerCase(),
          fromMap: (json, key) => <String, dynamic>{...json, 'uid': key},
        );

        if (matchedUsers.isEmpty) {
          throw FirebaseAuthException(
            code: 'user-not-found',
            message: 'Username tidak ditemukan.',
          );
        }

        final resolvedEmail = matchedUsers.first['email']?.toString().trim();
        if (resolvedEmail == null || resolvedEmail.isEmpty) {
          throw FirebaseAuthException(
            code: 'invalid-email',
            message: 'Email pada akun username ini belum terdaftar.',
          );
        }
        emailToUse = resolvedEmail;
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: emailToUse,
        password: _passwordController.text,
      );

      // Pastikan node /users/{uid} tetap terupdate saat login berhasil
      final user = credential.user;
      if (user != null) {
        await rtdbService.upsertUserProfile(user.uid, {
          'email': user.email ?? emailToUse,
          'lastLoginAt': ServerValue.timestamp,
        });
      }

      _onLoginSuccess(credential);
    } on FirebaseAuthException catch (e, stack) {
      await AppTelemetryService.instance.recordLog(
        app: MatrixAppSource.shopSphere,
        level: TelemetryLogLevel.warning,
        message: 'Auth gagal: ${e.code}',
        error: e,
        stackTrace: stack,
        extra: {'code': e.code},
      );
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_login_email_username_auth_exception',
      );
      await _saveShopLoginCrashReport(
        reason: 'shop_login_email_username_auth_exception',
        error: e,
        stackTrace: stack,
      );
      
      if (!mounted) return;
      if (e.code == 'user-not-found') {
        _showMessage(
          'Akun belum terdaftar. Mengarahkan ke halaman registrasi...',
          isError: false,
        );
        await AppNavigation.pushToUserRegistration(context);
        return;
      }

      _showMessage(e.message ?? 'Gagal login.', isError: true);
    } catch (e, stack) {
      await AppTelemetryService.instance.recordCrash(
        app: MatrixAppSource.shopSphere,
        error: e,
        stackTrace: stack,
        reason: 'ShopLoginScreen._loginWithEmailOrUsername',
        fatal: false,
      );
      await _saveShopLoginCrashReport(
        reason: 'shop_login_email_username_unexpected_error',
        error: e,
        stackTrace: stack,
      );
      await rtdbService.logAppError(
        source: 'ShopLoginScreen._loginWithEmailOrUsername',
        error: e,
        stackTrace: stack,
      );
      _showMessage('Terjadi kesalahan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // =========================================================================
  // 2. SHOW POPUP LOGIN PHONE NUMBER (OTP FIREBASE)
  // =========================================================================
  void _showPhoneLoginPopup() {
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
          builder: (context, setDialogState) {
            Future<void> sendOtp() async {
              final phone = phoneController.text.trim();
              if (phone.length < 10) {
                _showMessage(
                  'Masukkan nomor HP yang valid (contoh: +62812...)',
                  isError: true,
                );
                return;
              }
              setDialogState(() => dialogLoading = true);

              await _auth.verifyPhoneNumber(
                phoneNumber: phone,
                verificationCompleted: (PhoneAuthCredential credential) async {
                  // Auto-resolve di Android tertentu
                  final userCred = await _auth.signInWithCredential(credential);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _onLoginSuccess(userCred);
                },
                verificationFailed: (FirebaseAuthException e) {
                  setDialogState(() => dialogLoading = false);
                  _showMessage(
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
                _showMessage('Masukkan 6 digit kode OTP.', isError: true);
                return;
              }
              setDialogState(() => dialogLoading = true);
              try {
                final credential = PhoneAuthProvider.credential(
                  verificationId: verificationId!,
                  smsCode: otpController.text.trim(),
                );
                final userCred = await _auth.signInWithCredential(credential);
                if (ctx.mounted) Navigator.pop(ctx);
                _onLoginSuccess(userCred);
              } on FirebaseAuthException catch (e) {
                setDialogState(() => dialogLoading = false);
                _showMessage(e.message ?? 'Kode OTP salah.', isError: true);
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

  // =========================================================================
  // 3. LOGIN GOOGLE (FIREBASE NATIVE - google_sign_in v7+)
  // =========================================================================
  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();

      final GoogleSignInAccount googleUser = await googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      debugPrint('[ShopLogin] signInWithCredential sukses, uid=${user?.uid}');
      if (user == null || !mounted) return;

      final existingProfile = await rtdbService.getMap('users/${user.uid}');
      debugPrint('[ShopLogin] existingProfile=$existingProfile');

      final bool isRegisteredInRtdb =
          existingProfile != null && existingProfile.isNotEmpty;

      if (!mounted) return;
      if (!isRegisteredInRtdb) {
        debugPrint(
          '[ShopLogin] belum terdaftar di RTDB, panggil pushToUserRegistration',
        );
        unawaited(crashlyticsService.setUserIdentifier(user.uid));
        unawaited(crashlyticsService.setCustomKey('app_name', 'shop_sphere'));
        unawaited(
          crashlyticsService.log(
            'ShopLoginScreen: akun Google (${user.uid}) belum ada di RTDB, arahkan ke registrasi',
          ),
        );
        AppNavigation.pushToUserRegistration(context);
        return;
      }
      _onLoginSuccess(userCredential);
    } on GoogleSignInException catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_login_google_failed',
      );
      await _saveShopLoginCrashReport(
        reason: 'shop_login_google_failed',
        error: e,
        stackTrace: stack,
      );
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _showMessage(
          'Google Sign-In gagal: ${e.description ?? e.code.name}',
          isError: true,
        );
      }
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_login_google_failed',
      );
      await _saveShopLoginCrashReport(
        reason: 'shop_login_google_failed',
        error: e,
        stackTrace: stack,
      );
      _showMessage('Google Sign-In gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // =========================================================================
  // 4. LOGIN FACEBOOK (FIREBASE NATIVE)
  // =========================================================================
  Future<void> _loginWithFacebook() async {
    setState(() => _isLoading = true);
    try {
      final LoginResult result = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );

      if (result.status == LoginStatus.success && result.accessToken != null) {
        final OAuthCredential credential = FacebookAuthProvider.credential(
          result.accessToken!.tokenString,
        );
        final userCredential = await _auth.signInWithCredential(credential);
        _onLoginSuccess(userCredential);
      } else if (result.status == LoginStatus.cancelled) {
        // Dibatalkan user
      } else {
        _showMessage('Facebook Login gagal: ${result.message}', isError: true);
      }
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_login_facebook_failed',
      );
      await _saveShopLoginCrashReport(
        reason: 'shop_login_facebook_failed',
        error: e,
        stackTrace: stack,
      );
      _showMessage('Facebook Sign-In error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // =========================================================================
  // 5. LOGIN INSTAGRAM, TIKTOK, & WHATSAPP (CUSTOM TOKEN FLOW)
  // =========================================================================
  // Catatan: Instagram, TikTok, dan WhatsApp tidak memiliki OAuth provider
  // bawaan di Firebase Auth. Alur standarnya adalah:
  // 1. Buka WebView OAuth (IG/TikTok) atau kirim OTP WA via API (Fonnte/Twilio/Meta API).
  // 2. Backend/Cloud Function memverifikasi token & menghasilkan Firebase Custom Token.
  // 3. Flutter memanggil `_auth.signInWithCustomToken(customToken)`.
  Future<void> _loginWithCustomProvider(String providerName) async {
    setState(() => _isLoading = true);
    try {
      // Ganti bagian ini dengan pemanggilan OAuth WebView / API Backend Anda
      // Contoh:
      // final String customToken = await YourAuthService.authenticateWith(providerName);
      // final userCredential = await _auth.signInWithCustomToken(customToken);
      // _onLoginSuccess(userCredential.user);

      await Future.delayed(const Duration(milliseconds: 800));
      _showMessage(
        'Menghubungkan ke $providerName OAuth / Backend Custom Token...',
      );
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'shop_login_custom_token_failed',
      );
      await _saveShopLoginCrashReport(
        reason: 'shop_login_custom_token_failed',
        error: e,
        stackTrace: stack,
      );
      _showMessage('Gagal login dengan $providerName: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showWhatsAppLoginPopup() {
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
              _loginWithCustomProvider(
                'WhatsApp (${waController.text.trim()})',
              );
            },
            child: const Text('Kirim OTP WA'),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // UI BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Toko
                    Icon(
                      Icons.account_balance_rounded,
                      size: 64,
                      color: primaryColor,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Masuk',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Belanja lebih mudah dengan akun Anda',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 28),

                    // Input Username atau Email
                    TextFormField(
                      controller: _identifierController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Username atau Email',
                        prefixIcon: const Icon(Icons.person_outline),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Username atau email wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Input Password
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _loginWithEmailOrUsername(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.length < 6) {
                          return 'Password minimal 6 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Tombol Login Utama
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : _loginWithEmailOrUsername,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tombol Popup Phone Number
                    OutlinedButton.icon(
                      onPressed: _isLoading ? null : _showPhoneLoginPopup,
                      icon: const Icon(Icons.phone_android),
                      label: const Text('Masuk dengan Nomor Telepon (OTP)'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Divider
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey.shade300)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'Atau masuk dengan',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey.shade300)),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Tombol Sosial Media (Google, Facebook, Instagram, TikTok, WhatsApp)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        _SocialLoginButton(
                          label: 'Google',
                          icon: FontAwesomeIcons.google,
                          color: const Color(0xFFDB4437),
                          onTap: _isLoading ? null : _loginWithGoogle,
                        ),
                        _SocialLoginButton(
                          label: 'Facebook',
                          icon: FontAwesomeIcons.facebookF,
                          color: const Color(0xFF1877F2),
                          onTap: _isLoading ? null : _loginWithFacebook,
                        ),
                        _SocialLoginButton(
                          label: 'Instagram',
                          icon: FontAwesomeIcons.instagram,
                          color: const Color(0xFFE4405F),
                          onTap: _isLoading
                              ? null
                              : () => _loginWithCustomProvider('Instagram'),
                        ),
                        _SocialLoginButton(
                          label: 'TikTok',
                          icon: FontAwesomeIcons.tiktok,
                          color: Colors.black,
                          onTap: _isLoading
                              ? null
                              : () => _loginWithCustomProvider('TikTok'),
                        ),
                        _SocialLoginButton(
                          label: 'WhatsApp',
                          icon: FontAwesomeIcons.whatsapp,
                          color: const Color(0xFF25D366),
                          onTap: _isLoading ? null : _showWhatsAppLoginPopup,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialLoginButton extends StatelessWidget {
  final String label;
  final FaIconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _SocialLoginButton({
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
