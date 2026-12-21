// D:/matrixsphere/packages/shared_services/lib/config/login_portal_config.dart
import 'package:flutter/material.dart';

class LoginCapabilities {
  final bool showLoginOptions;
  final bool showLoginMethods;
  final bool enableLogin;

  final String? userRegisterRoute;
  final String? forgotPasswordRoute;
  final String? shopRegisterRoute;

  const LoginCapabilities({
    this.showLoginOptions = true,
    this.showLoginMethods = true,
    this.enableLogin = true,
    this.userRegisterRoute,
    this.forgotPasswordRoute,
    this.shopRegisterRoute,
  });

  const LoginCapabilities.minimalLogin()
      : showLoginOptions = true,
        showLoginMethods = true,
        enableLogin = true,
        userRegisterRoute = null,
        forgotPasswordRoute = null,
        shopRegisterRoute = null;

  bool get enableUserRegistration =>
      userRegisterRoute != null && userRegisterRoute!.trim().isNotEmpty;

  bool get enableForgotPassword =>
      forgotPasswordRoute != null && forgotPasswordRoute!.trim().isNotEmpty;

  bool get enableShopRegistration =>
      shopRegisterRoute != null && shopRegisterRoute!.trim().isNotEmpty;
}

class LoginPortalConfig {
  final String key;
  final String label;
  final String subtitle;
  final String initialRoute;
  final Color accentColor;
  final IconData icon;
  final LoginCapabilities capabilities;

  const LoginPortalConfig({
    required this.key,
    required this.label,
    this.subtitle = '',
    required this.initialRoute,
    required this.accentColor,
    this.icon = Icons.login_rounded,
    required this.capabilities,
  });
}

abstract final class MatrixLoginPortals {
  static const matrixSphere = LoginPortalConfig(
    key: 'matrix_sphere',
    label: 'Matrix Sphere',
    subtitle: 'Dashboard utama & administrasi sistem',
    initialRoute: '/home',
    accentColor: Color(0xFF25D366),
    icon: Icons.hub_rounded,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const clientConnect = LoginPortalConfig(
    key: 'client_connect',
    label: 'Client Connect',
    subtitle: 'Portal komunikasi & layanan klien',
    initialRoute: '/client/home',
    accentColor: Color(0xFF14B8A6),
    icon: Icons.support_agent_rounded,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const adminMikrotik = LoginPortalConfig(
    key: 'admin_mikrotik',
    label: 'Admin Mikrotik',
    subtitle: 'Monitoring router & jaringan',
    initialRoute: '/mikrotik/dashboard',
    accentColor: Color(0xFFEF4444),
    icon: Icons.router_rounded,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const shopSphere = LoginPortalConfig(
    key: 'shop_sphere',
    label: 'Shop Sphere',
    subtitle: 'Belanja, registrasi akun & reset password',
    initialRoute: '/shop/home',
    accentColor: Color(0xFF3B82F6),
    icon: Icons.shopping_bag_rounded,
    capabilities: LoginCapabilities(
      userRegisterRoute: '/auth/register/user',
      forgotPasswordRoute: '/auth/forgot-password',
    ),
  );

  static const sellerSphere = LoginPortalConfig(
    key: 'seller_sphere',
    label: 'Seller Sphere',
    subtitle: 'Kelola toko & pendaftaran toko baru',
    initialRoute: '/seller/home',
    accentColor: Color(0xFFFF9800),
    icon: Icons.storefront_rounded,
    capabilities: LoginCapabilities(
      shopRegisterRoute: '/auth/register/shop',
    ),
  );

  static const List<LoginPortalConfig> all = <LoginPortalConfig>[
    matrixSphere,
    shopSphere,
    sellerSphere,
    clientConnect,
    adminMikrotik,
  ];

  static LoginPortalConfig fromKey(String? rawKey) {
    final normalized = (rawKey ?? '').trim().toLowerCase();
    for (final portal in all) {
      if (portal.key == normalized) return portal;
    }
    return matrixSphere;
  }
}
