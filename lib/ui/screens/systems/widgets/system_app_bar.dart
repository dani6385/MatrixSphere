import 'package:flutter/material.dart';

class SystemAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isMatrixSphereAdmin;

  const SystemAppBar({
    super.key,
    required this.isMatrixSphereAdmin,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        isMatrixSphereAdmin
            ? 'System & Monitoring'
            : 'Sistem Operasional Seller',
      ),
    );
  }
}