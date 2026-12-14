// lib/peresentation/screens/home/matrix_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/matrix_appbar.dart';
import 'widgets/matrix_body.dart';
import 'widgets/matrix_main_drawer.dart';
import 'widgets/matrix_end_drawer.dart';

class SellerAttendanceScreen extends StatefulWidget {
  const SellerAttendanceScreen({super.key});

  @override
  State<SellerAttendanceScreen> createState() => _SellerAttendanceScreenState();
}

class _SellerAttendanceScreenState extends State<SellerAttendanceScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: MatrixAppBar(),
      drawer: MatrixMainDrawer(),
      endDrawer: MatrixEndDrawer(),
      body: MatrixBody(),
    );
  }
}