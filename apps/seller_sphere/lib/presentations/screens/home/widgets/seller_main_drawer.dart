// lib/peresentation/screens/home/SellerHome_main_drawer.dart
import 'package:flutter/material.dart';

class SellerHomeMainDrawer extends StatelessWidget {
  const SellerHomeMainDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: const [
          DrawerHeader(
            child: Text('Main Menu'),
          ),
        ],
      ),
    );
  }
}