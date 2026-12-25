// matrixsphere/apps/shop_sphere/lib/main.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:shared_services/shared_services.dart';

import 'navigations/shop_role_guard.dart';
import 'services/firebase_options.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // 1. Inisialisasi Firebase sekali di dalam try/catch
      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }
      } catch (e, st) {
        debugPrint('Firebase.initializeApp gagal: $e\n$st');
      }

      // 2. Inisialisasi UnifiedService (ini juga memasang FlutterError & PlatformDispatcher)
      if (Firebase.apps.isNotEmpty) {
        try {
          await UnifiedService.instance.initializeForApp(
            MatrixAppSource.shopSphere,
            enableCrashlyticsInDebug: false,
          );
        } catch (e, st) {
          debugPrint('UnifiedService.initializeForApp gagal: $e\n$st');
        }

        // 3. Pasang PreLoginDeviceTracker setelah UnifiedService siap
        try {
          await DeviceTracker.instance.startListening(
            app: MatrixAppSource.shopSphere,
          );
        } catch (e, st) {
          debugPrint('PreLoginDeviceTracker gagal: $e\n$st');
        }

        // 4. Sinkronkan ShopRoleGuard saat auth berubah (dengan guard try/catch)
        FirebaseAuth.instance.authStateChanges().listen((User? user) {
          unawaited(
            ShopRoleGuard.instance
                .syncFromUid(
                  user?.uid,
                  bypassAuth: true,
                )
                .catchError((Object e, StackTrace st) {
                  debugPrint('ShopRoleGuard.syncFromUid gagal: $e\n$st');
                }),
          );
        });
      }

      // 5. Bungkus FlutterError.onError SETELAH initializeForApp agar tidak tertimpa
      final previousFlutterError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        debugPrint('FlutterError: ${details.exceptionAsString()}');
        if (previousFlutterError != null) {
          previousFlutterError(details);
        } else {
          FlutterError.presentError(details);
          if (Firebase.apps.isNotEmpty) {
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
          }
        }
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
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
      builder: (context, child) {
        return ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
