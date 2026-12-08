// matrixsphere/apps/shop_sphere/lib/presentations/screens/orders/shop_order_screen.dart
import 'package:flutter/material.dart';

class ShopOrderScreen extends StatelessWidget {
  const ShopOrderScreen({
    super.key,
    required this.userId,
  });

  final String userId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan'),
      ),
      body: const Center(
        child: Text('ShopOrderScreen'),
      ),
    );
  }
}