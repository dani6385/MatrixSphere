import 'package:flutter/material.dart';

class SettingAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool hasUnsavedChanges;
  final bool isSaving;
  final VoidCallback? onSavePressed;
  final VoidCallback? onResetPressed;

  const SettingAppBar({
    super.key,
    this.title = 'Pengaturan',
    this.hasUnsavedChanges = false,
    this.isSaving = false,
    this.onSavePressed,
    this.onResetPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      title: Row(
        children: [
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (hasUnsavedChanges) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Belum disimpan',
                style: TextStyle(
                  color: scheme.onTertiaryContainer,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (onSavePressed != null)
          TextButton(
            onPressed: (hasUnsavedChanges && !isSaving) ? onSavePressed : null,
            child: const Text('Simpan'),
          ),
        if (onResetPressed != null)
          PopupMenuButton<String>(
            tooltip: 'Opsi Pengaturan',
            onSelected: (value) {
              if (value == 'reset') onResetPressed!();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'reset',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.restore, color: scheme.error),
                  title: Text(
                    'Kembalikan ke default',
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              ),
            ],
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: isSaving
            ? const LinearProgressIndicator(minHeight: 2)
            : const SizedBox(height: 2),
      ),
    );
  }
}
