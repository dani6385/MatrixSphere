import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

/// Dilempar ketika proses autentikasi berhasil terverifikasi (mis. OTP/OAuth/User),
/// namun akun belum terdaftar di sistem/database.
class AccountNotRegisteredException implements Exception {
  final String message;
  final String? method;
  final String? identifier;
  final String? name;
  final String? email;
  final String? phone;
  final Map<String, dynamic>? extraData;

  const AccountNotRegisteredException({
    this.message = 'Akun belum terdaftar. Silakan lengkapi pendaftaran.',
    this.method,
    this.identifier,
    this.name,
    this.email,
    this.phone,
    this.extraData,
  });

  @override
  String toString() => message;
}

class LoginResult {
  final String method;
  final String? identifier;
  final bool isRegistered;
  final String? name;
  final String? email;
  final String? phone;
  final Map<String, dynamic>? payload;

  const LoginResult({
    required this.method,
    this.identifier,
    this.isRegistered = true,
    this.name,
    this.email,
    this.phone,
    this.payload,
  });
}

class RegistrationPrefillData {
  final String? method;
  final String? identifier;
  final String? name;
  final String? email;
  final String? phone;
  final Map<String, dynamic>? extraData;

  const RegistrationPrefillData({
    this.method,
    this.identifier,
    this.name,
    this.email,
    this.phone,
    this.extraData,
  });
}

class ShopLoginScreen extends StatefulWidget {
  final Future<LoginResult?> Function(String phoneNumber)? onPhoneLogin;
  final Future<LoginResult?> Function(String usernameOrEmail, String password)?
  onCredentialsLogin;
  final Future<LoginResult?> Function()? onGoogleLogin;
  final Future<LoginResult?> Function()? onFacebookLogin;
  final Future<LoginResult?> Function()? onWhatsAppLogin;
  final Future<LoginResult?> Function()? onTikTokLogin;
  final Future<LoginResult?> Function()? onMicrosoftLogin;
  final void Function(BuildContext context, LoginResult result)? onLoginSuccess;
  final void Function(BuildContext context, RegistrationPrefillData prefill)?
  onNavigateToRegister;

  const ShopLoginScreen({
    super.key,
    this.onPhoneLogin,
    this.onCredentialsLogin,
    this.onGoogleLogin,
    this.onFacebookLogin,
    this.onWhatsAppLogin,
    this.onTikTokLogin,
    this.onMicrosoftLogin,
    this.onLoginSuccess,
    this.onNavigateToRegister,
  });

  @override
  State<ShopLoginScreen> createState() => _ShopLoginScreenState();
}

class _ShopLoginScreenState extends State<ShopLoginScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final GlobalKey<FormState> _phoneFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _credentialsFormKey = GlobalKey<FormState>();

  String _selectedCountryCode = '+62';
  bool _obscurePassword = true;
  bool _showCredentialsForm = true;
  bool _isLoading = false;

  static const Color _lilacPrimary = Color(0xFF9B7EF8);
  static const Color _lilacSoft = Color(0xFFD7C8FF);
  static const Color _lilacBadgeBg = Color(0xFFF3EEFF);

  @override
  void dispose() {
    _phoneController.dispose();
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _redirectToRegistration(RegistrationPrefillData prefill) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF6A4FB8),
          content: Text(
            'Akun belum terdaftar, mengalihkan ke halaman registrasi...',
          ),
        ),
      );

    widget.onNavigateToRegister?.call(context, prefill);
  }

  // Fallback internal jika onCredentialsLogin tidak dilempar dari luar
  Future<LoginResult?> _handleDefaultCredentialsLogin(
    String userOrEmail,
    String password,
  ) async {
    final input = userOrEmail.trim();
    final exists = await _authService.checkAccountRegistered(
      email: input.contains('@') ? input : null,
      username: !input.contains('@') ? input : null,
    );

    if (!exists) {
      throw AccountNotRegisteredException(
        method: 'credentials',
        identifier: input,
        email: input.contains('@') ? input : null,
      );
    }

    // Lanjut login jika akun terdaftar
    final user = await _authService.signInWithEmailPassword(
      email: input,
      password: password,
    );

    return LoginResult(
      method: 'credentials',
      identifier: user.email ?? input,
      isRegistered: true,
    );
  }

  // Gunakan widget.onCredentialsLogin jika ada, jika tidak pakai _handleDefaultCredentialsLogin
  Future<LoginResult?> _runCredentialsLogin(
    String userOrEmail,
    String password,
  ) {
    final handler = widget.onCredentialsLogin ?? _handleDefaultCredentialsLogin;
    return handler(userOrEmail, password);
  }

  Future<void> _handleAuthAction({
    required String method,
    required Future<LoginResult?> Function()? action,
    String? fallbackIdentifier,
    String? fallbackPhone,
    String? fallbackEmail,
  }) async {
    if (action == null || _isLoading) return;
    setState(() => _isLoading = true);

    try {
      final LoginResult? result = await action();
      if (!mounted) return;

      final finalResult =
          result ??
          LoginResult(
            method: method,
            identifier: fallbackIdentifier,
            phone: fallbackPhone,
            email: fallbackEmail,
          );

      // Jika callback mengembalikan isRegistered == false, arahkan ke RegistrationScreen
      if (!finalResult.isRegistered) {
        _redirectToRegistration(
          RegistrationPrefillData(
            method: finalResult.method,
            identifier: finalResult.identifier ?? fallbackIdentifier,
            name: finalResult.name,
            email: finalResult.email ?? fallbackEmail,
            phone: finalResult.phone ?? fallbackPhone,
            extraData: finalResult.payload,
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF2E7D32),
            content: Text(
              finalResult.identifier != null &&
                      finalResult.identifier!.isNotEmpty
                  ? 'Login berhasil (${finalResult.identifier})'
                  : 'Login via ${finalResult.method} berhasil',
            ),
          ),
        );

      widget.onLoginSuccess?.call(context, finalResult);
    } on AccountNotRegisteredException catch (e) {
      if (!mounted) return;
      _redirectToRegistration(
        RegistrationPrefillData(
          method: e.method ?? method,
          identifier: e.identifier ?? fallbackIdentifier,
          name: e.name,
          email: e.email ?? fallbackEmail,
          phone: e.phone ?? fallbackPhone,
          extraData: e.extraData,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red.shade700,
            content: Text('Gagal login: $e'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _submitPhoneLogin() {
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;
    final raw = _phoneController.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final fullPhone = '$_selectedCountryCode$raw';

    _handleAuthAction(
      method: 'phone',
      fallbackIdentifier: fullPhone,
      fallbackPhone: fullPhone,
      action: widget.onPhoneLogin != null
          ? () => widget.onPhoneLogin!(fullPhone)
          : null,
    );
  }

  void _submitCredentialsLogin() {
    if (!(_credentialsFormKey.currentState?.validate() ?? false)) return;
    final user = _userController.text.trim();
    final password = _passwordController.text;
    final looksLikeEmail = user.contains('@');

    _handleAuthAction(
      method: 'credentials',
      fallbackIdentifier: user,
      fallbackEmail: looksLikeEmail ? user : null,
      action: () => _runCredentialsLogin(user, password),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 68,
                        width: 68,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: _lilacBadgeBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          size: 34,
                          color: _lilacSoft,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Selamat Datang',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF222222),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Masuk untuk melanjutkan ke akun Anda',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF6E6E6E),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Form Nomor HP
                      Form(
                        key: _phoneFormKey,
                        child: TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          enabled: !_isLoading,
                          decoration: InputDecoration(
                            labelText: 'Nomor HP',
                            labelStyle: const TextStyle(color: _lilacSoft),
                            hintText: '81313795676',
                            hintStyle: const TextStyle(
                              color: Color(0xFFD6D6D6),
                            ),
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(
                                left: 14,
                                right: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedCountryCode,
                                      style: const TextStyle(
                                        color: Color(0xFFD6D6D6),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: '+62',
                                          child: Text('+62'),
                                        ),
                                        DropdownMenuItem(
                                          value: '+60',
                                          child: Text('+60'),
                                        ),
                                        DropdownMenuItem(
                                          value: '+65',
                                          child: Text('+65'),
                                        ),
                                      ],
                                      onChanged: _isLoading
                                          ? null
                                          : (val) {
                                              if (val != null) {
                                                setState(
                                                  () => _selectedCountryCode =
                                                      val,
                                                );
                                              }
                                            },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: _lilacSoft,
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: _lilacPrimary,
                                width: 1.8,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.red.shade400,
                              ),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: Colors.red.shade600,
                                width: 1.5,
                              ),
                            ),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return 'Masukkan nomor HP Anda';
                            }
                            if (!RegExp(r'^[0-9]{8,13}$').hasMatch(text)) {
                              return 'Format nomor HP tidak valid';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _isLoading ? null : _submitPhoneLogin,
                          icon: const Icon(
                            Icons.phone_android_rounded,
                            size: 20,
                          ),
                          label: const Text(
                            'Lanjutkan dengan Nomor HP',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _lilacSoft,
                            foregroundColor: const Color(0xFF4A3678),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextButton.icon(
                        onPressed: _isLoading
                            ? null
                            : () => setState(
                                () => _showCredentialsForm =
                                    !_showCredentialsForm,
                              ),
                        icon: Icon(
                          _showCredentialsForm
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.key_rounded,
                          color: _lilacPrimary,
                        ),
                        label: Text(
                          _showCredentialsForm
                              ? 'Sembunyikan Login User & Password'
                              : 'Masuk dengan User & Password',
                          style: const TextStyle(
                            color: _lilacPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      if (_showCredentialsForm) ...[
                        const SizedBox(height: 4),
                        Form(
                          key: _credentialsFormKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _userController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                enabled: !_isLoading,
                                decoration: InputDecoration(
                                  labelText: 'User / Email',
                                  hintText: 'Masukkan user atau email',
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: _lilacPrimary,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: _lilacPrimary,
                                      width: 1.6,
                                    ),
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'User atau email wajib diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                enabled: !_isLoading,
                                onFieldSubmitted: (_) =>
                                    _submitCredentialsLogin(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  hintText: 'Masukkan password',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: _lilacPrimary,
                                  ),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: _lilacPrimary,
                                      width: 1.6,
                                    ),
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Password wajib diisi';
                                  }
                                  if (value.length < 6) {
                                    return 'Password minimal 6 karakter';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 50,
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _isLoading
                                      ? null
                                      : _submitCredentialsLogin,
                                  icon: const Icon(
                                    Icons.login_rounded,
                                    size: 20,
                                  ),
                                  label: const Text(
                                    'Masuk dengan User & Password',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _lilacPrimary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(child: Divider(color: Colors.grey.shade200)),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'atau masuk dengan',
                              style: TextStyle(
                                color: Color(0xFF757575),
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: Colors.grey.shade200)),
                        ],
                      ),
                      const SizedBox(height: 18),

                      _SocialLoginButton(
                        label: 'Lanjutkan dengan WhatsApp',
                        backgroundColor: const Color(0xFF28C76F),
                        foregroundColor: Colors.white,
                        icon: const _BrandBadgeIcon(
                          text: 'WA',
                          bgColor: Colors.white,
                          textColor: Color(0xFF28C76F),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(
                                method: 'whatsapp',
                                action: widget.onWhatsAppLogin,
                              ),
                      ),
                      const SizedBox(height: 12),

                      _SocialLoginButton(
                        label: 'Lanjutkan dengan Google',
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF222222),
                        borderColor: const Color(0xFFE0E0E0),
                        icon: const _BrandBadgeIcon(
                          text: 'G',
                          bgColor: Color(0xFF4285F4),
                          textColor: Colors.white,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(
                                method: 'google',
                                action: widget.onGoogleLogin,
                              ),
                      ),
                      const SizedBox(height: 12),

                      _SocialLoginButton(
                        label: 'Lanjutkan dengan Facebook',
                        backgroundColor: const Color(0xFF1877F2),
                        foregroundColor: Colors.white,
                        icon: const _BrandBadgeIcon(
                          text: 'f',
                          bgColor: Colors.white,
                          textColor: Color(0xFF1877F2),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(
                                method: 'facebook',
                                action: widget.onFacebookLogin,
                              ),
                      ),
                      const SizedBox(height: 12),

                      _SocialLoginButton(
                        label: 'Lanjutkan dengan TikTok',
                        backgroundColor: const Color(0xFF000000),
                        foregroundColor: Colors.white,
                        icon: const Icon(
                          Icons.music_note_rounded,
                          color: Color(0xFF25F4EE),
                          size: 22,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(
                                method: 'tiktok',
                                action: widget.onTikTokLogin,
                              ),
                      ),

                      const SizedBox(height: 14),

                      // Link langsung ke RegistrationScreen jika pengguna ingin daftar manual
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Belum punya akun? ',
                            style: TextStyle(
                              color: Color(0xFF6E6E6E),
                              fontSize: 13.5,
                            ),
                          ),
                          GestureDetector(
                            onTap: _isLoading
                                ? null
                                : () => widget.onNavigateToRegister?.call(
                                    context,
                                    const RegistrationPrefillData(
                                      method: 'manual',
                                    ),
                                  ),
                            child: const Text(
                              'Daftar Sekarang',
                              style: TextStyle(
                                color: _lilacPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),
                      const Text(
                        'Dengan masuk, Anda menyetujui Syarat & Ketentuan serta Kebijakan Privasi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF7A7A7A),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.15),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

class _SocialLoginButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final Widget icon;
  final VoidCallback? onPressed;

  const _SocialLoginButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.onPressed,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          side: BorderSide(color: borderColor ?? backgroundColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 24),
          ],
        ),
      ),
    );
  }
}

class _BrandBadgeIcon extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const _BrandBadgeIcon({
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
