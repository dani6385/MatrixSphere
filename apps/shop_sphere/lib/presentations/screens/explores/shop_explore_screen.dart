// matrixsphere/apps/shop_sphere/lib/presentations/screens/explores/shop_explore_screen.dart
import 'package:flutter/material.dart';

class ShopExploreScreen extends StatelessWidget {
  final String userId;

  const ShopExploreScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jelajah'),
      ),
      body: const Center(
        child: Text('Shop Explore Screen'),
      ),
    );
  }
}