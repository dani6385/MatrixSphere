import 'package:flutter/material.dart';

class ResetPasswordAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onBack;
  final VoidCallback? onHelp;

  const ResetPasswordAppBar({
    super.key,
    this.onBack,
    this.onHelp,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      title: const Text(
        'Reset Password',
        style: TextStyle(fontWeight: FontWeight.w600),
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
            tooltip: 'Panduan Keamanan',
            onPressed: onHelp,
          ),
      ],
    );
  }
}
