// matrixsphere/lib/presentations/auth/options/widgets/login_option_appbar.dart
import 'package:flutter/material.dart';

class LoginOptionAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onHelp;

  const LoginOptionAppBar({
    super.key,
    this.title = 'Opsi Login',
    this.onBack,
    this.onHelp,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      centerTitle: false,
      elevation: 0,
      backgroundColor: theme.colorScheme.surface,
      foregroundColor: theme.colorScheme.onSurface,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Kembali',
        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
      ),
      actions: [
        if (onHelp != null)
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Bantuan Masuk',
            onPressed: onHelp,
          ),
      ],
    );
  }
}
