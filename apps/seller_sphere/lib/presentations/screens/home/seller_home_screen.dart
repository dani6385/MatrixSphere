// lib/peresentation/screens/home/SellerHome_home_screen.dart
import 'package:flutter/material.dart';
import 'widgets/seller_appbar.dart';
import 'widgets/seller_body.dart';
import 'widgets/seller_main_drawer.dart';
import 'widgets/seller_end_drawer.dart';

class SellerHomeScreen extends StatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  State<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends State<SellerHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: SellerHomeAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: SellerHomeMainDrawer(),
      endDrawer: SellerHomeEndDrawer(),
      body: SellerHomeBody(),
    );
  }
}