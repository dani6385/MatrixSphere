// matrixsphere/apps/lib/navigations/auth_routes.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';

List<RouteBase> authRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
}) {
  return <RouteBase>[
    // Halaman masuk utama
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => ShopLoginScreen(
        onCredentialsLogin: (userOrEmail, password) async {
          // Jika input berupa email, bisa langsung signInWithEmailAndPassword
          // Jika input berupa username, resolve dulu ke email/UID di database sebelum sign in
          return LoginResult(
            method: 'credentials',
            identifier: userOrEmail,
            payload: {'role': 'member'},
          );
        },
        onPhoneLogin: (phone) async {
          return null;
        
          // Panggil FirebaseAuth.instance.verifyPhoneNumber(...)
        },
        onGoogleLogin: () async {
          return null;
        
          // Panggil GoogleSignIn() -> FirebaseAuth.signInWithCredential(...)
        },
        onFacebookLogin: () async {
          return null;
        
          // Panggil FacebookAuth.instance.login() -> FirebaseAuth.signInWithCredential(...)
        },
        onWhatsAppLogin: () async {
          return null;
        
          // Kirim OTP via WhatsApp Cloud API / Fonnte / Twilio -> verifikasi Custom Token Firebase
        },
        onTikTokLogin: () async {
          return null;
        
          // Jalankan TikTok Login Kit OAuth -> tukar authCode di backend -> Firebase Custom Token
        },
      ),
    ),

    /*/ Halaman pilihan metode masuk (opsional)
    GoRoute(
      path: AppRoutes.loginOption,
      name: 'loginOption',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const LoginOptionScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'forgotPassword',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ResetPasswordScreen(),
    ) 
    // Halaman lupa kata sandi
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'forgotPassword',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),

    // Halaman pendaftaran pengguna baru
    GoRoute(
      path: AppRoutes.userRegistration,
      name: 'userRegistration',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const UserRegistrationScreen(),
    ),

    // Halaman pendaftaran toko / shop
    GoRoute(
      path: AppRoutes.shopRegistration,
      name: 'shopRegistration',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ShopRegistrationScreen(),
    ),

    // Halaman verifikasi email
    GoRoute(
      path: AppRoutes.verifyEmail,
      name: 'verifyEmail',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const VerifyEmailScreen(),
    ),

    // Halaman atur ulang kata sandi
    GoRoute(
      path: AppRoutes.resetPassword,
      name: 'resetPassword',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const ResetPasswordScreen(),
    ),*/
  ];
}
