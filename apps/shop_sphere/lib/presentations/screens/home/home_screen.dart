// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_main_drawer.dart';
import 'widgets/home_end_drawer.dart';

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
      drawer: HomeMainDrawer(),
      endDrawer: HomeEndDrawer(),
      body: ShopBody(),
    );
  }
}