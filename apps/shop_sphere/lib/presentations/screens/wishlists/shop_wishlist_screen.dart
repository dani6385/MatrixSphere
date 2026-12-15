// matrixsphere/apps/shop_sphere/lib/peresentation/screens/Wishlist/shop_Wishlist_screen.dart
import 'package:flutter/material.dart';
import 'widgets/shop_appbar.dart';
import 'widgets/shop_body.dart';
import 'widgets/shop_main_drawer.dart';
import 'widgets/shop_end_drawer.dart';

class ShopWishlistScreen extends StatefulWidget {
  const ShopWishlistScreen({super.key});

  @override
  State<ShopWishlistScreen> createState() => _ShopWishlistScreenState();
}

class _ShopWishlistScreenState extends State<ShopWishlistScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: ShopAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: ShopMainDrawer(),
      endDrawer: ShopEndDrawer(),
      body: ShopBody(),
    );
  }
}