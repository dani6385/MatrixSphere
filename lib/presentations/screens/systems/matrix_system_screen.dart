// matrixsphere/apps/shop_sphere/lib/peresentation/screens/Cart/shop_Cart_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_appbar.dart';
import 'widgets/matrix_body.dart';
import 'widgets/matrix_main_drawer.dart';
import 'widgets/matrix_end_drawer.dart';

class MatrixSystemScreen extends StatefulWidget {
  const MatrixSystemScreen({super.key});

  @override
  State<MatrixSystemScreen> createState() => _MatrixSystemScreenState();
}

class _MatrixSystemScreenState extends State<MatrixSystemScreen> {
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