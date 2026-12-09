// matrixsphere/lib/config/login_config.dart
import 'package:flutter/material.dart';
import '../models/login_models.dart';

class LoginConfig {
  final String appName;
  final String title;
  final String subtitle;
  final IconData headerIcon;
  final Color primaryColor;
  final Color softColor;
  final Color badgeBgColor;
  final List<String> countryCodes;
  final String defaultCountryCode;
  final bool showPhoneLogin;
  final bool showCredentialsLogin;
  final bool showWhatsApp;
  final bool showGoogle;
  final bool showFacebook;
  final bool showTikTok;
  final bool showMicrosoft;
  final PhoneLoginHandler? onPhoneLogin;
  final CredentialsLoginHandler? onCredentialsLogin;
  final SocialLoginHandler? onWhatsAppLogin;
  final SocialLoginHandler? onGoogleLogin;
  final SocialLoginHandler? onFacebookLogin;
  final SocialLoginHandler? onTikTokLogin;
  final SocialLoginHandler? onMicrosoftLogin;
  final LoginSuccessCallback? onLoginSuccess;
  final NavigateRegisterCallback? onNavigateToRegister;

  const LoginConfig({
    required this.appName,
    this.title = 'Selamat Datang',
    this.subtitle = 'Masuk untuk melanjutkan ke akun Anda',
    this.headerIcon = Icons.storefront_rounded,
    this.primaryColor = const Color(0xFF9B7EF8),
    this.softColor = const Color(0xFFD7C8FF),
    this.badgeBgColor = const Color(0xFFF3EEFF),
    this.countryCodes = const ['+62', '+60', '+65'],
    this.defaultCountryCode = '+62',
    this.showPhoneLogin = true,
    this.showCredentialsLogin = true,
    this.showWhatsApp = true,
    this.showGoogle = true,
    this.showFacebook = true,
    this.showTikTok = true,
    this.showMicrosoft = false,
    this.onPhoneLogin,
    this.onCredentialsLogin,
    this.onWhatsAppLogin,
    this.onGoogleLogin,
    this.onFacebookLogin,
    this.onTikTokLogin,
    this.onMicrosoftLogin,
    this.onLoginSuccess,
    this.onNavigateToRegister,
  });
}