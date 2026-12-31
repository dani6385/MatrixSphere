import 'package:flutter/material.dart';
import '../following_screen.dart';

class FollowingBody extends StatelessWidget {
  const FollowingBody({
    super.key,
    required this.stores,
    required this.liveOnly,
    required this.selectedCategory,
    required this.onRefresh,
    required this.onClearFilter,
    required this.onJoinLive,
    required this.onOpenStore,
    required this.onToggleFollow,
  });

  final List<FollowingStoreItem> stores;
  final bool liveOnly;
  final String selectedCategory;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearFilter;
  final ValueChanged<FollowingStoreItem> onJoinLive;
  final ValueChanged<FollowingStoreItem> onOpenStore;
  final ValueChanged<FollowingStoreItem> onToggleFollow;

  @override
  Widget build(BuildContext context) {
    final liveStores = stores.where((s) => s.isLive).toList();
    final offlineStores = liveOnly
        ? const <FollowingStoreItem>[]
        : stores.where((s) => !s.isLive).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: stores.isEmpty
          ? ListView(
              padding: EdgeInsets.only(
                bottom: 110 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                const SizedBox(height: 96),
                const Icon(Icons.storefront_outlined, size: 52),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Tidak ada toko yang cocok dengan filter.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: onClearFilter,
                    child: const Text('Reset Filter'),
                  ),
                ),
              ],
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                110 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                if (liveStores.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.sensors_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Sedang Streaming (${liveStores.length})',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 162,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: liveStores.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => _LiveStoreCard(
                        store: liveStores[i],
                        onTap: () => onJoinLive(liveStores[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (offlineStores.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Semua Toko Diikuti',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (selectedCategory != 'Semua')
                        Chip(
                          label: Text(selectedCategory),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...offlineStores.map(
                    (store) => _FollowingStoreTile(
                      store: store,
                      onOpenStore: () => onOpenStore(store),
                      onToggleFollow: () => onToggleFollow(store),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _LiveStoreCard extends StatelessWidget {
  const _LiveStoreCard({required this.store, required this.onTap});

  final FollowingStoreItem store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: 220,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.error,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'LIVE',
                        style: TextStyle(
                          color: colors.onError,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.visibility_rounded,
                      size: 14,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${store.viewerCount}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  store.liveTitle ?? 'Sesi live berlangsung',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.play_circle_fill_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Tonton Sekarang',
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FollowingStoreTile extends StatelessWidget {
  const _FollowingStoreTile({
    required this.store,
    required this.onOpenStore,
    required this.onToggleFollow,
  });

  final FollowingStoreItem store;
  final VoidCallback onOpenStore;
  final VoidCallback onToggleFollow;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onOpenStore,
        leading: CircleAvatar(
          backgroundImage: store.avatarUrl != null && store.avatarUrl!.isNotEmpty
              ? NetworkImage(store.avatarUrl!)
              : null,
          child: (store.avatarUrl == null || store.avatarUrl!.isEmpty)
              ? Text(store.name[0].toUpperCase())
              : null,
        ),
        title: Text(
          store.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          store.newProductsCount > 0
              ? '${store.category} • ★ ${store.rating} • ${store.newProductsCount} produk baru'
              : '${store.category} • ★ ${store.rating}',
        ),
        trailing: OutlinedButton(
          onPressed: onToggleFollow,
          child: Text(store.isFollowing ? 'Diikuti' : 'Ikuti'),
        ),
      ),
    );
  }
}
