// matrixsphere/lib/peresentation/screens/home/matrix_main_drawer.dart
import 'package:flutter/material.dart';

class MatrixMonitorMainDrawer extends StatelessWidget {
  const MatrixMonitorMainDrawer({super.key});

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