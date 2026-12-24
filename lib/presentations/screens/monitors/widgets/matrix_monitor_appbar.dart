// lib/peresentation/screens/home/widgets/matrix_appbar.dart
import 'package:flutter/material.dart';

class MatrixMonitorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MatrixMonitorAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Matrix Monitor'),
      actions: [
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () {
              Scaffold.of(context).openEndDrawer();
            },
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
