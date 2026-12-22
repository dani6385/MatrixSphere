// matrixsphere/apps/seller_sphere/lib/main.dart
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
          const PortalAccessPolicy(appSource: MatrixAppSource.sellerSphere),
        );
        MatrixLoginPortals.lockFromAppSource(MatrixAppSource.sellerSphere);

        // 2. Inisialisasi telemetri terpusat (Crashlytics + RTDB + Analytics)
        await UnifiedService.instance.initializeForApp(
          MatrixAppSource.sellerSphere,
          enableCrashlyticsInDebug: false,
        );
        await UnifiedService.instance.setCustomKey('module', 'Seller_Sphere');
        await matrixSessionAuth.syncWithFirebaseAuth();
      } catch (e, stack) {
        debugPrint('Gagal inisialisasi Firebase / UnifiedService: $e/n$stack');
      }

      // 3. Menjalankan aplikasi utama
      runApp(const SellerSphere());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di SS Seller Sphere: $error/n$stackTrace');
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.sellerSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'Uncaught Zone Error (SS Seller Sphere)',
          fatal: true,
        ),
      );
    },
  );
}

class SellerSphere extends StatefulWidget {
  const SellerSphere({super.key});

  @override
  State<SellerSphere> createState() => _SellerSphere();
}

class _SellerSphere extends State<SellerSphere> {
  late final GoRouter _router = appRouter;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SS Seller Sphere',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
