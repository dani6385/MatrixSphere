import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Kumpulan URL dan skema deep-link resmi untuk membuka aplikasi Shop Sphere
/// dari aplikasi lain dalam monorepo Matrix Sphere (misalnya Seller Sphere).
class ShopSphereLinks {
  ShopSphereLinks._();

  /// Deep-link custom scheme menuju halaman `/user-registration` di Shop Sphere.
  /// Menggunakan host `open` agar path `/user-registration` langsung terbaca
  /// oleh GoRouter saat aplikasi dibuka dari cold start maupun warm start.
  static const String deepLinkUserRegistration =
      'shopsphere://open/user-registration';

  /// URL web produksi halaman User Registration Shop Sphere (Hosting Firebase).
  /// Dipakai di Web serta sebagai fallback default bila aplikasi Shop Sphere
  /// belum terpasang di perangkat.
  static const String webUserRegistrationUrl =
      'https://ss-shop-sph.web.app/user-registration';

  /// URL Play Store untuk mengunduh Shop Sphere (`applicationId = com.shop.sphere`).
  /// Ganti parameter `fallbackUrl` ke konstanta ini saat aplikasi sudah tayang
  /// di Play Store.
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.shop.sphere';
}

/// Hasil percobaan membuka halaman User Registration Shop Sphere.
enum ShopSphereLaunchResult {
  /// Aplikasi Shop Sphere terpasang dan berhasil dibuka.
  openedApp,

  /// Aplikasi tidak tersedia (atau berjalan di Web), sehingga fallback URL dibuka.
  openedFallback,

  /// Baik deep-link aplikasi maupun fallback URL gagal dibuka.
  failed,
}

/// Membuka halaman User Registration di aplikasi Shop Sphere.
///
/// Perilaku per platform:
/// - **Web (`kIsWeb`)**: membuka [fallbackUrl] (default:
///   [ShopSphereLinks.webUserRegistrationUrl]) di tab eksternal.
/// - **Mobile (Android / iOS)**: mencoba membuka deep-link
///   [ShopSphereLinks.deepLinkUserRegistration].
///   - Jika aplikasi Shop Sphere terpasang dan berhasil diluncurkan, pada
///     Android aplikasi pemanggil akan ditutup via `SystemNavigator.pop()`
///     bila [closeCurrentAndroidApp] bernilai `true` (iOS tidak mengizinkan
///     penutupan aplikasi secara programatis).
///   - Jika aplikasi tidak terpasang / gagal diluncurkan, membuka [fallbackUrl]
///     (default: [ShopSphereLinks.webUserRegistrationUrl]; siap diganti ke
///     [ShopSphereLinks.playStoreUrl] kapan saja).
Future<ShopSphereLaunchResult> openShopSphereUserRegistration({
  String? fallbackUrl,
  bool closeCurrentAndroidApp = true,
}) async {
  final Uri fallbackUri = Uri.parse(
    fallbackUrl ?? ShopSphereLinks.webUserRegistrationUrl,
  );

  if (kIsWeb) {
    final opened = await _tryLaunchExternal(fallbackUri, webNewTab: true);
    return opened
        ? ShopSphereLaunchResult.openedFallback
        : ShopSphereLaunchResult.failed;
  }

  final Uri deepLinkUri = Uri.parse(ShopSphereLinks.deepLinkUserRegistration);
  final bool openedApp = await _tryLaunchExternal(deepLinkUri);

  if (openedApp) {
    if (closeCurrentAndroidApp &&
        defaultTargetPlatform == TargetPlatform.android) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await SystemNavigator.pop();
    }
    return ShopSphereLaunchResult.openedApp;
  }

  final bool openedFallback = await _tryLaunchExternal(fallbackUri);
  return openedFallback
      ? ShopSphereLaunchResult.openedFallback
      : ShopSphereLaunchResult.failed;
}

Future<bool> _tryLaunchExternal(Uri uri, {bool webNewTab = false}) async {
  try {
    return await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: webNewTab ? '_blank' : null,
    );
  } catch (e) {
    debugPrint('Gagal membuka URI $uri: $e');
    return false;
  }
}
