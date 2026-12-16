import 'package:flutter/material.dart';

class OwnerLoginAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;

  const OwnerLoginAppBar({
    super.key,
    this.title = 'Masuk ke Seller Sphere',
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      centerTitle: true,
      elevation: 0,
      actions: actions,
    );
  }
}
