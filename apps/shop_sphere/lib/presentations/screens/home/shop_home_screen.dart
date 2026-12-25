// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/shop_home_appbar.dart';
import 'widgets/shop_home_body.dart';
import 'widgets/shop_home_main_drawer.dart';
import 'widgets/shop_home_end_drawer.dart';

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
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: ShopMainDrawer(),
      endDrawer: ShopEndDrawer(),
      body: ShopBody(),
    );
  }
}