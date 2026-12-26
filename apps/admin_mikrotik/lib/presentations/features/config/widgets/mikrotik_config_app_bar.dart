import 'package:flutter/material.dart';
import 'package:shared_core/core/sync_controller.dart';

class MikrotikConfigAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String shopId;
  final bool hasUnsavedChanges;
  final SyncController? syncController;
  final VoidCallback? onOpenDrawer;
  final VoidCallback? onSave;
  final VoidCallback? onTestConnection;
  final VoidCallback? onResetDefault;

  const MikrotikConfigAppBar({
    super.key,
    this.title = 'Konfigurasi Mikrotik',
    required this.shopId,
    this.hasUnsavedChanges = false,
    this.syncController,
    this.onOpenDrawer,
    this.onSave,
    this.onTestConnection,
    this.onResetDefault,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cleanShop = shopId.trim().isEmpty ? 'belum-diatur' : shopId.trim();

    return AppBar(
      elevation: 1,
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Navigasi',
          onPressed: onOpenDrawer ?? () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hasUnsavedChanges) ...[
                const SizedBox(width: 6),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: scheme.tertiary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
          Text(
            'ShopID: $cleanShop • RTDB Sync',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        _buildSyncAction(),
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'save') onSave?.call();
            if (value == 'test') onTestConnection?.call();
            if (value == 'reset') onResetDefault?.call();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'save', child: Text('Simpan ke RTDB')),
            PopupMenuItem(value: 'test', child: Text('Uji Koneksi & Load RTDB')),
            PopupMenuItem(value: 'reset', child: Text('Reset Default')),
          ],
        ),
      ],
    );
  }

  Widget _buildSyncAction() {
    Widget buildButton(bool syncing) {
      if (syncing) {
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      }
      return IconButton(
        icon: const Icon(Icons.cloud_upload_outlined),
        tooltip: 'Simpan Konfigurasi ke RTDB',
        onPressed: onSave,
      );
    }

    final controller = syncController;
    if (controller == null) return buildButton(false);

    return ListenableBuilder(
      listenable: controller,
      builder: (_, __) => buildButton(controller.isSyncing),
    );
  }
}
