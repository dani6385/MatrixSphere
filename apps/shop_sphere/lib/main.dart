// matrixsphere/apps/shop_sphere/lib/main.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:shared_services/helper/pre_login_device_tracker.dart';

import 'package:shared_services/shared_services.dart';

import 'navigations/shop_role_guard.dart';

// Jika proyek Anda sudah punya firebase_options.dart:
// import 'firebase_options.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp();

      await UnifiedService.instance.initializeForApp(
        MatrixAppSource.shopSphere,
      );
      await PreLoginDeviceTracker.instance.startListening(
        app: MatrixAppSource.shopSphere,
      );

      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            // options: DefaultFirebaseOptions.currentPlatform,
          );
        }
      } catch (e, st) {
        debugPrint('Firebase.initializeApp gagal: $e\n$st');
      }

      if (Firebase.apps.isNotEmpty) {
        await UnifiedService.instance.initializeForApp(
          MatrixAppSource.shopSphere,
          enableCrashlyticsInDebug: false,
        );

        // Pasang listener auth di luar Firebase.initializeApp()
        // dan setelah Firebase siap.
        FirebaseAuth.instance.authStateChanges().listen((User? user) {
          unawaited(
            ShopRoleGuard.instance.syncFromUid(
              user?.uid,
              // Tetap true selama masih ingin masuk ke Home dulu;
              // ubah ke false saat guard login sudah siap diberlakukan.
              bypassAuth: true,
            ),
          );
        });
      }

      // Pasang handler tambahan jika tetap ingin mencetak debug log lokal,
      // namun tetap meneruskan ke UnifiedService agar crash tercatat di RTDB/Crashlytics.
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
            app: MatrixAppSource.shopSphere,
            error: details.exception,
            stackTrace: details.stack,
            reason: details.context?.toDescription() ?? 'FlutterError',
            fatal: true,
            flutterDetails: details,
          ),
        );
      };

      runApp(const ShopSphere());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di ShopSphere: $error\n$stackTrace');
      if (Firebase.apps.isNotEmpty) {
        unawaited(
          UnifiedService.instance.recordCrash(
            app: MatrixAppSource.shopSphere,
            error: error,
            stackTrace: stackTrace,
            reason: 'runZonedGuarded',
            fatal: true,
          ),
        );
      }
    },
  );
}

class ShopSphere extends StatelessWidget {
  const ShopSphere({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Shop Sphere',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.light, // paksa light dulu untuk tes
      routerConfig: appRouter,
      builder: (context, child) {
        // Pastikan selalu ada latar belakang solid jika child null saat transisi
        return ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
