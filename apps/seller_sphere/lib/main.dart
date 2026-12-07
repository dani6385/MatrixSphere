import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_services/shared_services.dart';
import 'services/firebase_options.dart';
import 'navigations/app_router.dart';

void main() async {
  // 1. Memastikan binding Flutter siap sebelum menjalankan kode asynchronous (Firebase)
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Menginisialisasi Firebase agar FirebaseAuth di appRouter tidak error saat aplikasi dibuka
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  try {
    await crashlyticsService.initialize();
    await crashlyticsService.setCustomKey('app_name', 'seller_sphere');
    await crashlyticsService.setCustomKey('module', 'seller_sphere');
  } catch (e, stack) {
    debugPrint('Gagal menginisialisasi Crashlytics: $e\n$stack');
  }
  // 3. Menjalankan aplikasi utama
  runApp(const SellerSphere());
}

class SellerSphere extends StatelessWidget {
  const SellerSphere({super.key});

  @override
  Widget build(BuildContext context) {
    // Menggunakan MaterialApp.router agar navigasi dikendalikan sepenuhnya oleh go_router
    return MaterialApp.router(
      title: 'SellerSphere',
      debugShowCheckedModeBanner:
          false, // Menghilangkan pita "DEBUG" di pojok kanan atas
      theme: ThemeData.light(), // Tema terang Anda
      darkTheme: ThemeData.dark(), // Tema gelap Anda
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
