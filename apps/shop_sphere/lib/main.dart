// matrixsphere/apps/shop_sphere/lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';
import 'services/firebase_options.dart';
import 'navigations/app_router.dart';

void main() {
  runZonedGuarded(
    () async {
      // 1. Memastikan binding Flutter siap sebelum menjalankan kode asynchronous (Firebase)
      WidgetsFlutterBinding.ensureInitialized();

      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        MatrixPortalConfig.lock(
          const PortalAccessPolicy(appSource: MatrixAppSource.shopSphere),
        );
        MatrixLoginPortals.lockFromAppSource(MatrixAppSource.shopSphere);

        // 2. Inisialisasi telemetri terpusat (Crashlytics + RTDB + Analytics)
        await UnifiedService.instance.initializeForApp(
          MatrixAppSource.shopSphere,
          enableCrashlyticsInDebug: false,
        );
        await UnifiedService.instance.setCustomKey('module', 'Shop_Sphere');
        await matrixSessionAuth.syncWithFirebaseAuth();
      } catch (e, stack) {
        debugPrint('Gagal inisialisasi Firebase / UnifiedService: $e/n$stack');
      }

      // 3. Menjalankan aplikasi utama
      runApp(const ShopSphere());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di SS Shop Sphere: $error/n$stackTrace');
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'Uncaught Zone Error (SS Shop Sphere)',
          fatal: true,
        ),
      );
    },
  );
}

class ShopSphere extends StatefulWidget {
  const ShopSphere({super.key});

  @override
  State<ShopSphere> createState() => _ShopSphereState();
}

class _ShopSphereState extends State<ShopSphere> {
  late final GoRouter _router = appRouter;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SS Shop Sphere',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
