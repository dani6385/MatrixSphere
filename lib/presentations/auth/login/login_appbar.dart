import 'package:flutter/material.dart';

class LoginAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;

  const LoginAppBar({
    super.key,
    this.title = '',
    this.actions,
  });

  @override
  Size get preferredSize =>
      title.isEmpty ? Size.zero : const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    if (title.isEmpty) {
      return const SizedBox.shrink();
    }
    return AppBar(
      title: Text(title),
      actions: actions,
    );
  }
}