// lib/peresentation/screens/home/matrix_home_screen.dart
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
      appBar: MatrixAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: MatrixMainDrawer(),
      endDrawer: MatrixEndDrawer(),
      body: MatrixBody(),
    );
  }
}