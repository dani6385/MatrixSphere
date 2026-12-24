// lib/presentations/screens/auth/login_option/widgets/login_option_appbar.dart
import 'package:flutter/material.dart';

class LoginOptionAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onBack;
  final VoidCallback? onQuickFill;

  const LoginOptionAppBar({
    super.key,
    this.onBack,
    this.onQuickFill,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Login Option'),
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Kembali',
        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
      ),
      actions: [
        if (onQuickFill != null)
          TextButton.icon(
            onPressed: onQuickFill,
            icon: const Icon(Icons.bolt_outlined, size: 18),
            label: const Text('Isi Cepat'),
          ),
      ],
    );
  }
}
