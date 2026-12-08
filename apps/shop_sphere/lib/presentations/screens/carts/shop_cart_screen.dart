// matrixsphere/apps/shop_sphere/lib/presentations/screens/carts/shop_cart_screen.dart
import 'package:flutter/material.dart';

class ShopCartScreen extends StatelessWidget {
  final String userId;

  const ShopCartScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
      ),
      body: const Center(
        child: Text('Halaman Keranjang'),
      ),
    );
  }
}