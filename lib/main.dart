// matrixsphere/apps/admin_mikrotik/lib/main.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:shared_services/shared_services.dart';

// Jika proyek Anda sudah punya firebase_options.dart untuk admin_mikrotik:
// import 'firebase_options.dart';

void main() {
  bootstrapUnifiedApp(
    app: MatrixAppSource.matrixSphere,
    // firebaseOptions: DefaultFirebaseOptions.currentPlatform,
    enableCrashlyticsInDebug: false,
    appBuilder: () => const MatrixSphere(),
  );
}

class MatrixSphere extends StatelessWidget {
  const MatrixSphere({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Matrix Sphere',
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
