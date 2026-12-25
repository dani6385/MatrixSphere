// matrixsphere/lib/main.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/helper/pre_login_device_tracker.dart';
import 'package:shared_services/shared_services.dart';

import 'navigations/app_router.dart';
import 'navigations/matrix_role_guard.dart';
import 'services/firebase_options.dart';

void main() {
  runZonedGuarded(
    () async {
      // 1. Memastikan binding Flutter siap sebelum menjalankan kode asynchronous (Firebase)
      WidgetsFlutterBinding.ensureInitialized();

      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }
      } catch (e, st) {
        debugPrint('Firebase.initializeApp gagal: $e\n$st');
      }

      if (Firebase.apps.isNotEmpty) {
        // 2. Inisialisasi telemetri terpusat (Crashlytics + RTDB + Analytics)
        await UnifiedService.instance.initializeForApp(
          MatrixAppSource.matrixSphere,
          enableCrashlyticsInDebug: false,
        );
        await UnifiedService.instance.setCustomKey('module', 'Matrix_sphere');
        await PreLoginDeviceTracker.instance.startListening(
          app: MatrixAppSource.matrixSphere,
        );
        await matrixSessionAuth.syncWithFirebaseAuth();

        FirebaseAuth.instance.authStateChanges().listen((User? user) {
          unawaited(
            MatrixRoleGuard.instance.syncFromUid(
              uid: user?.uid,
              signOutOnReject: false,
            ),
          );
        });
      }

      final previousFlutterError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        debugPrint('FlutterError: ${details.exceptionAsString()}');
        if (previousFlutterError != null) {
          previousFlutterError(details);
          return;
        }
        FlutterError.presentError(details);
        unawaited(
          UnifiedService.instance.recordCrash(
            app: MatrixAppSource.matrixSphere,
            error: details.exception,
            stackTrace: details.stack,
            reason: details.context?.toDescription() ?? 'FlutterError',
            fatal: true,
            flutterDetails: details,
          ),
        );
      };

      // 3. Menjalankan aplikasi utama
      runApp(const MatrixSphere());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di MatrixSphere: $error\n$stackTrace');
      unawaited(
        UnifiedService.instance.recordCrash(
          app: MatrixAppSource.matrixSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'Uncaught Zone Error (MatrixSphere)',
          fatal: true,
        ),
      );
    },
  );
}

class MatrixSphere extends StatelessWidget {
  const MatrixSphere({super.key});

  @override
  Widget build(BuildContext context) {
    // Menggunakan MaterialApp.router agar navigasi dikendalikan sepenuhnya oleh go_router
    return MaterialApp.router(
      title: 'MatrixSphere',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
