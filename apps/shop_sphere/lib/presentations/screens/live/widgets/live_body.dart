import 'package:flutter/material.dart';

import '../data/live_data.dart';

class LiveBody extends StatelessWidget {
  const LiveBody({
    super.key,
    required this.streamsStream,
    this.errorMessage,
    required this.searchController,
    required this.query,
    required this.filter,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.onOpenFollow,
    required this.onTapStream,
    required this.applyFilters,
  });

  final Stream<List<SellerLiveStreamItem>> streamsStream;
  final String? errorMessage;
  final TextEditingController searchController;
  final String query;
  final LiveFilter filter;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final ValueChanged<LiveFilter> onFilterChanged;
  final VoidCallback onRefresh;
  final VoidCallback onOpenFollow;
  final ValueChanged<SellerLiveStreamItem> onTapStream;
  final List<SellerLiveStreamItem> Function(List<SellerLiveStreamItem> source)
      applyFilters;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: searchController,
            onChanged: onQueryChanged,
            decoration: InputDecoration(
              hintText: 'Cari siaran atau nama toko...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: onClearQuery,
                    )
                  : null,
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.45,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              for (final option in LiveFilter.values) ...[
                ChoiceChip(
                  label: Text(option.label),
                  selected: filter == option,
                  onSelected: (_) => onFilterChanged(option),
                ),
                if (option != LiveFilter.values.last) const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<SellerLiveStreamItem>>(
            stream: streamsStream,
            builder: (context, snapshot) {
              final resolvedError =
                  errorMessage ??
                  (snapshot.hasError ? '${snapshot.error}' : null);

              if (resolvedError != null && !snapshot.hasData) {
                return _EmptyLiveState(
                  hasQuery: false,
                  errorMessage: resolvedError,
                  onRefresh: onRefresh,
                  onOpenFollow: onOpenFollow,
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final items = applyFilters(
                snapshot.data ?? const <SellerLiveStreamItem>[],
              );

              if (items.isEmpty) {
                return _EmptyLiveState(
                  hasQuery: query.trim().isNotEmpty || filter != LiveFilter.all,
                  onRefresh: onRefresh,
                  onOpenFollow: onOpenFollow,
                );
              }

              return RefreshIndicator(
                onRefresh: () async => onRefresh(),
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.72,
                      ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _LiveStreamCard(
                      item: item,
                      onTap: () => onTapStream(item),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LiveStreamCard extends StatelessWidget {
  const _LiveStreamCard({required this.item, required this.onTap});

  final SellerLiveStreamItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (item.thumbnailUrl != null)
                    Image.network(
                      item.thumbnailUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _fallbackStage(colorScheme, item.isLive),
                    )
                  else
                    _fallbackStage(colorScheme, item.isLive),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: item.isLive
                            ? Colors.red.shade600
                            : Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.isLive
                                ? Icons.circle
                                : Icons.schedule_rounded,
                            size: item.isLive ? 8 : 12,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item.isLive ? 'LIVE' : 'SEGERA',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (item.isLive)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.visibility_outlined,
                              size: 12,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${item.viewerCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackStage(ColorScheme colorScheme, bool isLive) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLive
              ? [Colors.red.shade400, colorScheme.primary]
              : [
                  colorScheme.surfaceContainerHighest,
                  colorScheme.primaryContainer,
                ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.live_tv_rounded,
          size: 40,
          color: Colors.white.withValues(alpha: 0.88),
        ),
      ),
    );
  }
}

class _EmptyLiveState extends StatelessWidget {
  const _EmptyLiveState({
    required this.hasQuery,
    this.errorMessage,
    required this.onRefresh,
    required this.onOpenFollow,
  });

  final bool hasQuery;
  final String? errorMessage;
  final VoidCallback onRefresh;
  final VoidCallback onOpenFollow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: colorScheme.primaryContainer,
              child: Icon(
                Icons.live_tv_rounded,
                size: 34,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              errorMessage != null
                  ? 'Gagal memuat daftar live'
                  : (hasQuery
                        ? 'Tidak ada siaran yang cocok'
                        : 'Belum ada siaran langsung dari seller'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ??
                  'Saat seller memulai live streaming dari Seller Sphere, '
                      'siarannya akan muncul otomatis di sini.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onOpenFollow,
                  icon: const Icon(Icons.dynamic_feed_rounded, size: 18),
                  label: const Text('Lihat Feed / Follow'),
                ),
                OutlinedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Muat Ulang'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class LiveStreamDetailSheet extends StatelessWidget {
  const LiveStreamDetailSheet({
    super.key,
    required this.item,
    required this.onOpenCart,
  });

  final SellerLiveStreamItem item;
  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.thumbnailUrl != null)
                      Image.network(
                        item.thumbnailUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ColoredBox(
                      color: Colors.black.withValues(alpha: 0.45),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.isLive
                                  ? Icons.play_circle_fill_rounded
                                  : Icons.schedule_rounded,
                              size: 52,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.isLive
                                  ? 'Channel siap dihubungkan'
                                  : 'Siaran belum dimulai',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${item.shopName} • ${item.category} • ${item.viewerCount} penonton',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (item.streamUrl != null) ...[
              const SizedBox(height: 10),
              Text(
                'Sumber stream: ${item.streamUrl}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onOpenCart,
              icon: const Icon(Icons.shopping_cart_rounded),
              label: const Text('Buka Keranjang'),
            ),
          ],
        ),
      ),
    );
  }
}
