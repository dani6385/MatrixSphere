import 'package:flutter/material.dart';

class WalletAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? portalLabel;
  final bool isBusy;
  final VoidCallback? onRefresh;

  const WalletAppBar({
    super.key,
    this.title = 'Dompet & Saldo',
    this.portalLabel,
    this.isBusy = false,
    this.onRefresh,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final subtitle = portalLabel?.trim();
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title),
          if (subtitle != null && subtitle.isNotEmpty)
            Text(
              subtitle,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      actions: [
        if (onRefresh != null)
          IconButton(
            tooltip: 'Muat ulang saldo',
            onPressed: isBusy ? null : onRefresh,
            icon: isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
      ],
    );
  }
}
