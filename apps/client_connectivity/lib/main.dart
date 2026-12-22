// matrixsphere/apps/admin_mikrotik/lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_router.dart';

void main() {
  runZonedGuarded(
    () async {
      // 1. Memastikan binding Flutter siap sebelum menjalankan kode asynchronous (Firebase)
      WidgetsFlutterBinding.ensureInitialized();

      try {} catch (e, stack) {
        debugPrint('Gagal inisialisasi Firebase / UnifiedService: $e/n$stack');
      }

      // 3. Menjalankan aplikasi utama
      runApp(const ClientConnectivity());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di ClientConnectivity: $error/n$stackTrace');
    },
  );
}

class ClientConnectivity extends StatefulWidget {
  const ClientConnectivity({super.key});

  @override
  State<ClientConnectivity> createState() => _ClientConnectivity();
}

class _ClientConnectivity extends State<ClientConnectivity> {
  late final GoRouter _router = appRouter;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CC Client Connectivity',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
