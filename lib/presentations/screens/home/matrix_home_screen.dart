// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_appbar.dart';
import 'widgets/matrix_body.dart';
import 'widgets/matrix_main_drawer.dart';
import 'widgets/matrix_end_drawer.dart';

class MatrixHomeScreen extends StatefulWidget {
  const MatrixHomeScreen({super.key});

  @override
  State<MatrixHomeScreen> createState() => _MatrixHomeScreenState();
}

class _MatrixHomeScreenState extends State<MatrixHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: ShopAppBar(),
      drawer: ShopMainDrawer(),
      endDrawer: ShopEndDrawer(),
      body: MatrixBody(),
    );
  }
}