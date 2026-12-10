// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/shop_appbar.dart';
import 'widgets/shop_body.dart';
import 'widgets/shop_main_drawer.dart';
import 'widgets/shop_end_drawer.dart';

class ShopHomeScreen extends StatefulWidget {
  const ShopHomeScreen({super.key});

  @override
  State<ShopHomeScreen> createState() => _ShopHomeScreenState();
}

class _ShopHomeScreenState extends State<ShopHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: ShopAppBar(),
      drawer: ShopMainDrawer(),
      endDrawer: ShopEndDrawer(),
      body: ShopBody(),
    );
  }
}