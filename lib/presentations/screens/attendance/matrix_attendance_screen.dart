// matrixsphere/apps/shop_sphere/lib/peresentation/screens/Wishlist/shop_Wishlist_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_appbar.dart';
import 'widgets/matrix_body.dart';
import 'widgets/matrix_main_drawer.dart';
import 'widgets/matrix_end_drawer.dart';

class MatrixAttendanceScreen extends StatefulWidget {
  const MatrixAttendanceScreen({super.key});

  @override
  State<MatrixAttendanceScreen> createState() => _MatrixAttendanceScreenState();
}

class _MatrixAttendanceScreenState extends State<MatrixAttendanceScreen> {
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