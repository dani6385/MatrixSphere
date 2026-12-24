// ClientConnectivity/apps/admin_mikrotik/lib/main.dart
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'navigations/app_router.dart';

import 'package:shared_services/shared_services.dart';
void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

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
          MatrixAppSource.clientConnect,
          enableCrashlyticsInDebug: false,
        );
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
            app: MatrixAppSource.clientConnect,
            error: details.exception,
            stackTrace: details.stack,
            reason: details.context?.toDescription() ?? 'FlutterError',
            fatal: true,
            flutterDetails: details,
          ),
        );
      };

      runApp(const ClientConnectivity());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di clientConnect: $error\n$stackTrace');
      if (Firebase.apps.isNotEmpty) {
        unawaited(
          UnifiedService.instance.recordCrash(
            app: MatrixAppSource.clientConnect,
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

class ClientConnectivity extends StatelessWidget {
  const ClientConnectivity({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Client Connect',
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
