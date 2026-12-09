import 'package:flutter/material.dart';
import '../core/login_core.dart';
import '../widgets/login_methods.dart';
import '../services/login_service.dart';
import '../models/login_models.dart';
import '../utils/login_utils.dart';
import '../widgets/login_widgets.dart';

class LoginBody extends StatefulWidget {
  const LoginBody({super.key});

  @override
  State<LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<LoginBody> {
  final LoginService _service = LoginService();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> _phoneFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _credentialsFormKey = GlobalKey<FormState>();

  String _countryCode = '+62';
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _initializedCode = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedCode) {
      _countryCode = LoginScope.of(context).defaultCountryCode;
      _initializedCode = true;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setLoading(bool value) {
    if (mounted) setState(() => _isLoading = value);
  }

  @override
  Widget build(BuildContext context) {
    final config = LoginScope.of(context);
    final theme = Theme.of(context);

    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 68,
                    width: 68,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: config.badgeBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      config.headerIcon,
                      size: 34,
                      color: config.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    config.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    config.subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  if (config.showCredentialsLogin)
                    Form(
                      key: _credentialsFormKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _userController,
                            enabled: !_isLoading,
                            validator: LoginUtils.validateUserOrEmail,
                            decoration: InputDecoration(
                              labelText: 'User / Email',
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: config.primaryColor,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            enabled: !_isLoading,
                            validator: LoginUtils.validatePassword,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: config.primaryColor,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 50,
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isLoading
                                  ? null
                                  : () => LoginMethods.submitCredentials(
                                      context: context,
                                      formKey: _credentialsFormKey,
                                      userController: _userController,
                                      passwordController: _passwordController,
                                      service: _service,
                                      setLoading: _setLoading,
                                    ),
                              icon: const Icon(Icons.login_rounded, size: 20),
                              label: const Text('Masuk dengan User & Password'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: config.primaryColor,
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
                  if (config.showPhoneLogin) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _isLoading
                            ? null
                            : () => LoginMethods.openPhonePopup(
                                context: context,
                                formKey: _phoneFormKey,
                                phoneController: _phoneController,
                                countryCode: _countryCode,
                                onCountryChanged: (v) =>
                                    setState(() => _countryCode = v),
                                service: _service,
                                setLoading: _setLoading,
                              ),
                        icon: const Icon(Icons.phone_android_rounded, size: 20),
                        label: const Text('Lanjutkan dengan Nomor HP'),
                        style: FilledButton.styleFrom(
                          backgroundColor: config.softColor,
                          foregroundColor: const Color(0xFF4A3678),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (config.showWhatsApp) ...[
                    SocialLoginButton(
                      label: 'Lanjutkan dengan WhatsApp',
                      backgroundColor: const Color(0xFF28C76F),
                      foregroundColor: Colors.white,
                      icon: const BrandBadgeIcon(
                        text: 'WA',
                        bgColor: Colors.white,
                        textColor: Color(0xFF28C76F),
                      ),
                      onPressed: _isLoading
                          ? null
                          : () => _service.executeAuth(
                              context: context,
                              config: config,
                              method: 'whatsapp',
                              action: config.onWhatsAppLogin,
                              setLoading: _setLoading,
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (config.showGoogle) ...[
                    SocialLoginButton(
                      label: 'Lanjutkan dengan Google',
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF222222),
                      borderColor: const Color(0xFFE0E0E0),
                      icon: const BrandBadgeIcon(
                        text: 'G',
                        bgColor: Color(0xFF4285F4),
                        textColor: Colors.white,
                      ),
                      onPressed: _isLoading
                          ? null
                          : () => _service.executeAuth(
                              context: context,
                              config: config,
                              method: 'google',
                              action: config.onGoogleLogin,
                              setLoading: _setLoading,
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (config.showFacebook) ...[
                    SocialLoginButton(
                      label: 'Lanjutkan dengan Facebook',
                      backgroundColor: const Color(0xFF1877F2),
                      foregroundColor: Colors.white,
                      icon: const BrandBadgeIcon(
                        text: 'f',
                        bgColor: Colors.white,
                        textColor: Color(0xFF1877F2),
                      ),
                      onPressed: _isLoading
                          ? null
                          : () => _service.executeAuth(
                              context: context,
                              config: config,
                              method: 'facebook',
                              action: config.onFacebookLogin,
                              setLoading: _setLoading,
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (config.showTikTok) ...[
                    SocialLoginButton(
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
                          : () => _service.executeAuth(
                              context: context,
                              config: config,
                              method: 'tiktok',
                              action: config.onTikTokLogin,
                              setLoading: _setLoading,
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (config.showMicrosoft) ...[
                    SocialLoginButton(
                      label: 'Lanjutkan dengan Microsoft',
                      backgroundColor: const Color(0xFF2F2F2F),
                      foregroundColor: Colors.white,
                      icon: const BrandBadgeIcon(
                        text: 'M',
                        bgColor: Color(0xFF00A4EF),
                        textColor: Colors.white,
                      ),
                      onPressed: _isLoading
                          ? null
                          : () => _service.executeAuth(
                              context: context,
                              config: config,
                              method: 'microsoft',
                              action: config.onMicrosoftLogin,
                              setLoading: _setLoading,
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun? '),
                      GestureDetector(
                        onTap: _isLoading
                            ? null
                            : () => config.onNavigateToRegister?.call(
                                const RegistrationPrefillData(method: 'manual'),
                              ),
                        child: Text(
                          'Daftar Sekarang',
                          style: TextStyle(
                            color: config.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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
    );
  }
}
