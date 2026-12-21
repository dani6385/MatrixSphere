// matrixsphere/apps/client_connectivity/lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:shared_services/shared_services.dart';

import 'navigations/app_router.dart';
import 'services/firebase_options.dart';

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
          const PortalAccessPolicy(appSource: MatrixAppSource.clientConnect),
        );
        // 2. Inisialisasi telemetri terpusat (Crashlytics + RTDB + Analytics)
        await UnifiedService.instance.initializeForApp(
          MatrixAppSource.clientConnect,
          enableCrashlyticsInDebug: false,
        );
        await UnifiedService.instance.setCustomKey('module', 'Client_Connect');
        await matrixSessionAuth.syncWithFirebaseAuth();
      } catch (e, stack) {
        debugPrint('Gagal inisialisasi Firebase / UnifiedService: $e/n$stack');
      }

      // 3. Menjalankan aplikasi utama
      runApp(const ClientConnect());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di ClientConnect: $error/n$stackTrace');
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.clientConnect,
          error: error,
          stackTrace: stackTrace,
          reason: 'Uncaught Zone Error (Client Connect)',
          fatal: true,
        ),
      );
    },
  );
}

class ClientConnect extends StatelessWidget {
  const ClientConnect({super.key});

  @override
  Widget build(BuildContext context) {
    // Menggunakan MaterialApp.router agar navigasi dikendalikan sepenuhnya oleh go_router
    return MaterialApp.router(
      title: 'CC Client Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
