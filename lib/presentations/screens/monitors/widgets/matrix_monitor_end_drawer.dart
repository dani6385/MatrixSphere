// matrixsphere/lib/peresentation/screens/home/matrix_end_drawer.dart
import 'package:flutter/material.dart';

class MatrixMonitorEndDrawer extends StatelessWidget {
  const MatrixMonitorEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: const [
          DrawerHeader(
            child: Text('End Drawer'),
          ),
        ],
      ),
    );
  }
}