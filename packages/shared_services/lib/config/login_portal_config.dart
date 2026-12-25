// D:/matrixsphere/packages/shared_services/lib/config/login_portal_config.dart
import 'package:flutter/material.dart';
import 'package:shared_services/services/unified_services.dart';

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
  static const LoginPortalConfig shopSphere = LoginPortalConfig(
    key: 'shopSphere',
    label: 'ShopSphere',
    initialRoute: '/login',
    accentColor: Colors.deepPurple,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const LoginPortalConfig sellerSphere = LoginPortalConfig(
    key: 'sellerSphere',
    label: 'SellerSphere',
    initialRoute: '/login',
    accentColor: Colors.teal,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const LoginPortalConfig clientConnect = LoginPortalConfig(
    key: 'clientConnect',
    label: 'ClientConnect',
    initialRoute: '/login',
    accentColor: Colors.blue,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const LoginPortalConfig adminMikrotik = LoginPortalConfig(
    key: 'adminMikrotik',
    label: 'AdminMikrotik',
    initialRoute: '/login',
    accentColor: Colors.orange,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static const LoginPortalConfig matrixSphere = LoginPortalConfig(
    key: 'matrixSphere',
    label: 'MatrixSphere',
    initialRoute: '/login',
    accentColor: Colors.indigo,
    capabilities: LoginCapabilities.minimalLogin(),
  );

  static LoginPortalConfig? _lockedPortal;

  static LoginPortalConfig? get lockedPortal => _lockedPortal;
  static bool get isLocked => _lockedPortal != null;

  static void lock(LoginPortalConfig portal) {
    _lockedPortal = portal;
  }

  static void lockFromAppSource(MatrixAppSource source) {
    _lockedPortal = switch (source) {
      MatrixAppSource.shopSphere => shopSphere,
      MatrixAppSource.sellerSphere => sellerSphere,
      MatrixAppSource.clientConnect => clientConnect,
      MatrixAppSource.adminMikrotik => adminMikrotik,
      MatrixAppSource.matrixSphere => matrixSphere,
    };
  }

  static LoginPortalConfig? resolve({String? rawKey}) {
    if (_lockedPortal != null) return _lockedPortal!;
    return fromKey(rawKey);
  }

  static LoginPortalConfig? fromKey(String? rawKey) {
    switch (rawKey?.trim().toLowerCase()) {
      case 'shopsphere':
        return shopSphere;
      case 'sellersphere':
        return sellerSphere;
      case 'clientconnect':
        return clientConnect;
      case 'adminmikrotik':
        return adminMikrotik;
      case 'matrixsphere':
        return matrixSphere;
      default:
        return null;
    }
  }
}
