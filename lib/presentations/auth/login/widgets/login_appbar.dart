import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

import '../data/login_data.dart';

class LoginAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final MatrixAppSource appSource;
  final VoidCallback? onBack;

  const LoginAppBar({
    super.key,
    this.title,
    this.appSource = MatrixAppSource.matrixSphere,
    this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final resolvedTitle = title ?? LoginData.configFor(appSource).title;

    return AppBar(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: colorScheme.surfaceContainerLowest,
      foregroundColor: colorScheme.onSurface,
      leading: onBack != null
          ? IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: onBack,
            )
          : null,
      title: Text(
        resolvedTitle,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}
