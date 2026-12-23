import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/home/data/home_data.dart';

class HomeEndDrawer extends StatelessWidget {
  final List<SellerNotificationItem> notifications;
  final VoidCallback onMarkAllRead;
  final ValueChanged<String> onQuickFilterStock;

  const HomeEndDrawer({
    super.key,
    required this.notifications,
    required this.onMarkAllRead,
    required this.onQuickFilterStock,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Notifikasi & Aksi Cepat',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  TextButton(
                    onPressed: onMarkAllRead,
                    child: const Text('Tandai dibaca'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Semua Stok'),
                    onPressed: () {
                      Navigator.pop(context);
                      onQuickFilterStock('all');
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.warning_amber_rounded, size: 16),
                    label: const Text('Stok Menipis'),
                    onPressed: () {
                      Navigator.pop(context);
                      onQuickFilterStock('low');
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.block_rounded, size: 16),
                    label: const Text('Habis'),
                    onPressed: () {
                      Navigator.pop(context);
                      onQuickFilterStock('out');
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                itemCount: notifications.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = notifications[index];
                  return ListTile(
                    tileColor: item.isUnread
                        ? Theme.of(context)
                            .colorScheme
                            .primaryContainer
                            .withValues(alpha: 0.25)
                        : null,
                    leading: Icon(
                      item.isUnread
                          ? Icons.mark_email_unread_outlined
                          : Icons.drafts_outlined,
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight:
                            item.isUnread ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text('${item.subtitle}\n${item.timeAgo}'),
                    isThreeLine: true,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
