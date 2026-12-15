// matrixsphere/apps/shop_sphere/lib/peresentation/screens/Explore/shop_Explore_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_appbar.dart';
import 'widgets/matrix_body.dart';
import 'widgets/matrix_main_drawer.dart';
import 'widgets/matrix_end_drawer.dart';

class MatrixAnalyticsScreen extends StatefulWidget {
  const MatrixAnalyticsScreen({super.key});

  @override
  State<MatrixAnalyticsScreen> createState() => _MatrixAnalyticsScreenState();
}

class _MatrixAnalyticsScreenState extends State<MatrixAnalyticsScreen> {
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