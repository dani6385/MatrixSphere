// matrixsphere/apps/shop_sphere/lib/presentations/screens/wishlists/shop_wishlist_screen.dart
import 'package:flutter/material.dart';

class ShopWishlistScreen extends StatefulWidget {
  const ShopWishlistScreen({
    super.key,
    this.userId = '',
  });

  final String userId;

  @override
  State<ShopWishlistScreen> createState() => _ShopWishlistScreenState();
}

class _ShopWishlistScreenState extends State<ShopWishlistScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wishlist'),
      ),
      body: const Center(
        child: Text('ShopWishlistScreen'),
      ),
    );
  }
}