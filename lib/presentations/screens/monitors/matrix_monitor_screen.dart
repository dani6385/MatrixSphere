// matrixsphere/apps/shop_sphere/lib/peresentation/screens/order/shop_order_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_monitor_appbar.dart';
import 'widgets/matrix_monitor_body.dart';
import 'widgets/matrix_monitor_main_drawer.dart';
import 'widgets/matrix_monitor_end_drawer.dart';

class MatrixMonitorScreen extends StatefulWidget {
  const MatrixMonitorScreen({super.key});

  @override
  State<MatrixMonitorScreen> createState() => _MatrixMonitorScreenState();
}

class _MatrixMonitorScreenState extends State<MatrixMonitorScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: MatrixMonitorAppBar(),
      drawer: MatrixMonitorMainDrawer(),
      endDrawer: MatrixMonitorEndDrawer(),
      body: MatrixMonitorBody(),
    );
  }
}