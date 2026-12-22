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
      runApp(const AdminMikrotik());
    },
    (error, stackTrace) {
      debugPrint('Uncaught error di AdminMikrotik: $error/n$stackTrace');
    },
  );
}

class AdminMikrotik extends StatefulWidget {
  const AdminMikrotik({super.key});

  @override
  State<AdminMikrotik> createState() => _AdminMikrotik();
}

class _AdminMikrotik extends State<AdminMikrotik> {
  late final GoRouter _router = appRouter;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Admin Mikrotik',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
