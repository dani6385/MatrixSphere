import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_services/shared_services.dart';
import 'services/firebase_options.dart';
import 'navigations/app_router.dart';

void main() {
  runZonedGuarded(
    () async {
      // 1. Memastikan binding Flutter siap sebelum menjalankan kode asynchronous (Firebase)
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await AppTelemetryService.instance.initializeForApp(MatrixAppSource.sellerSphere);

      try {
        // 2. Inisialisasi Crashlytics bawaan dan set metadata aplikasi
        //await crashlyticsService.initialize(enableInDebug: true);
        await crashlyticsService.setCustomKey('app_name', 'seller_sphere');
        await crashlyticsService.setCustomKey('module', 'seller_sphere');

        // 3. Inisialisasi telemetri terpusat (log & crash ke RTDB + Crashlytics)
        await AppTelemetryService.instance.initializeForApp(
          MatrixAppSource.sellerSphere,
          //isReleaseMode: true, // set false jika tidak ingin kirim di mode debug
        );
      } catch (e, stack) {
        debugPrint('Gagal inisialisasi Crashlytics / Telemetry: $e\n$stack');
      }

      // 4. Menjalankan aplikasi utama
      runApp(const SellerSphere());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di SellerSphere: $error\n$stackTrace');
      unawaited(
        AppTelemetryService.instance.recordCrash(
          app: MatrixAppSource.sellerSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'Uncaught Zone Error (Sphere)',
          fatal: true,
        ),
      );
    },
  );
}

class SellerSphere extends StatelessWidget {
  const SellerSphere({super.key});

  @override
  Widget build(BuildContext context) {
    // Menggunakan MaterialApp.router agar navigasi dikendalikan sepenuhnya oleh go_router
    return MaterialApp.router(
      title: 'SellerSphere',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
