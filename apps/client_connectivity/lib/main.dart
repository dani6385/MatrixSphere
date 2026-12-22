// ClientConnectivity/apps/admin_mikrotik/lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_router.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        debugPrint('FlutterError: ${details.exceptionAsString()}');
      };

      runApp(const ClientConnectivity());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di ClientConnectivity: $error\n$stackTrace');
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
