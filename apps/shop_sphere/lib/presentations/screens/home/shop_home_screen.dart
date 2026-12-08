// matrixsphere/apps/shop_sphere/lib/presentations/screens/home/shop_home_screen.dart
import 'package:flutter/material.dart';

class ShopHomeScreen extends StatelessWidget {
  final String userId;

  const ShopHomeScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
      ),
      body: const Center(
        child: Text('Shop Home Screen'),
      ),
    );
  }
}