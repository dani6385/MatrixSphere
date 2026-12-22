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
      runApp(const ShopSphere());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di ShopSphere: $error/n$stackTrace');
    },
  );
}

class ShopSphere extends StatefulWidget {
  const ShopSphere({super.key});

  @override
  State<ShopSphere> createState() => _ShopSphere();
}

class _ShopSphere extends State<ShopSphere> {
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
