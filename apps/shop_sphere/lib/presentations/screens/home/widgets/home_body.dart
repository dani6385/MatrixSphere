import 'package:flutter/material.dart';
import 'package:shop_sphere/presentations/screens/home/data/home_data.dart';

class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.data,
    this.onPullRefresh,
    this.onBannerTap,
    this.onCategoryTap,
    this.onSeeAllCategories,
    this.onSeeAllFlashSale,
    this.onProductTap,
    this.onToggleWishlist,
    this.onWalletTap,
    this.onOrdersTap,
  });

  final ShopHomeData data;
  final Future<void> Function()? onPullRefresh;
  final ValueChanged<ShopPromoBanner>? onBannerTap;
  final ValueChanged<ShopCategoryItem>? onCategoryTap;
  final VoidCallback? onSeeAllCategories;
  final VoidCallback? onSeeAllFlashSale;
  final ValueChanged<ShopProductItem>? onProductTap;
  final ValueChanged<ShopProductItem>? onToggleWishlist;
  final VoidCallback? onWalletTap;
  final VoidCallback? onOrdersTap;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onPullRefresh ?? () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (data.banners.isNotEmpty) ...[
            _PromoBannerCarousel(
              banners: data.banners,
              onTap: onBannerTap,
            ),
            const SizedBox(height: 14),
          ],
          _QuickAccountStrip(
            walletBalance: data.walletBalance,
            coins: data.coins,
            pendingOrdersCount: data.pendingOrdersCount,
            onWalletTap: onWalletTap,
            onOrdersTap: onOrdersTap,
          ),
          const SizedBox(height: 18),
          _SectionHeader(
            title: 'Kategori Pilihan',
            actionLabel: 'Semua',
            onActionTap: onSeeAllCategories,
          ),
          const SizedBox(height: 10),
          _CategoryGrid(
            categories: data.categories,
            onTap: onCategoryTap,
          ),
          if (data.flashSaleProducts.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionHeader(
              title: 'Flash Sale',
              actionLabel: 'Lihat Semua',
              onActionTap: onSeeAllFlashSale,
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 215,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: data.flashSaleProducts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, index) {
                  final product = data.flashSaleProducts[index];
                  return SizedBox(
                    width: 152,
                    child: _ProductCard(
                      product: product,
                      onTap: () => onProductTap?.call(product),
                      onToggleWishlist: () => onToggleWishlist?.call(product),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 20),
          const _SectionHeader(title: 'Rekomendasi Untukmu'),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: data.recommendedProducts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.68,
            ),
            itemBuilder: (_, index) {
              final product = data.recommendedProducts[index];
              return _ProductCard(
                product: product,
                onTap: () => onProductTap?.call(product),
                onToggleWishlist: () => onToggleWishlist?.call(product),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PromoBannerCarousel extends StatelessWidget {
  const _PromoBannerCarousel({
    required this.banners,
    this.onTap,
  });

  final List<ShopPromoBanner> banners;
  final ValueChanged<ShopPromoBanner>? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 132,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.96),
        itemCount: banners.length,
        itemBuilder: (_, index) {
          final banner = banners[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onTap?.call(banner),
              child: Ink(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.tertiary],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.onPrimary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        banner.badgeText,
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          banner.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          banner.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onPrimary.withValues(alpha: 0.9),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QuickAccountStrip extends StatelessWidget {
  const _QuickAccountStrip({
    required this.walletBalance,
    required this.coins,
    required this.pendingOrdersCount,
    this.onWalletTap,
    this.onOrdersTap,
  });

  final String walletBalance;
  final int coins;
  final int pendingOrdersCount;
  final VoidCallback? onWalletTap;
  final VoidCallback? onOrdersTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onWalletTap,
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(walletBalance, style: theme.textTheme.labelLarge),
                          Text('$coins Koin', style: theme.textTheme.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(width: 1, height: 28, color: theme.dividerColor),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: onOrdersTap,
                child: Row(
                  children: [
                    Badge(
                      isLabelVisible: pendingOrdersCount > 0,
                      label: Text('$pendingOrdersCount'),
                      child: const Icon(Icons.receipt_long_outlined, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pesanan Aktif',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    this.onTap,
  });

  final List<ShopCategoryItem> categories;
  final ValueChanged<ShopCategoryItem>? onTap;

  @override
  Widget build(BuildContext context) {
    final visible = categories.take(8).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visible.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 8,
        mainAxisSpacing: 10,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (_, index) {
        final item = visible[index];
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onTap?.call(item),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .primaryContainer
                    .withValues(alpha: 0.6),
                child: Icon(item.icon, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    this.onTap,
    this.onToggleWishlist,
  });

  final ShopProductItem product;
  final VoidCallback? onTap;
  final VoidCallback? onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0.5,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: colors.surfaceContainerHighest,
                    child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                        ? Image.network(product.imageUrl!, fit: BoxFit.cover)
                        : const Icon(Icons.inventory_2_outlined, size: 36),
                  ),
                  if (product.discountPercent != null)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.error,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '-${product.discountPercent}%',
                          style: TextStyle(
                            color: colors.onError,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        product.isWishlisted
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: product.isWishlisted ? colors.error : null,
                      ),
                      onPressed: onToggleWishlist,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.priceLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 13, color: Colors.amber),
                      const SizedBox(width: 2),
                      Text(
                        product.rating.toStringAsFixed(1),
                        style: theme.textTheme.labelSmall,
                      ),
                      const Spacer(),
                      Text(
                        '${product.soldCount} terjual',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.hintColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
