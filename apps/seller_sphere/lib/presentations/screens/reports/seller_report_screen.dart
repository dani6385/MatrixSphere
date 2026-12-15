// lib/peresentation/screens/home/matrix_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_appbar.dart';
import 'widgets/matrix_body.dart';
import 'widgets/matrix_main_drawer.dart';
import 'widgets/matrix_end_drawer.dart';

class SellerReportScreen extends StatefulWidget {
  const SellerReportScreen({super.key});

  @override
  State<SellerReportScreen> createState() => _SellerReportScreenState();
}

class _SellerReportScreenState extends State<SellerReportScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: MatrixAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: MatrixMainDrawer(),
      endDrawer: MatrixEndDrawer(),
      body: MatrixBody(),
    );
  }
}