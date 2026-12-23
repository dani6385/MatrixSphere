import 'package:flutter/material.dart';

class ShopPromoBanner {
  const ShopPromoBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.route,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String subtitle;
  final String badgeText;
  final String route;
  final String? imageUrl;
}

class ShopCategoryItem {
  const ShopCategoryItem({
    required this.id,
    required this.name,
    required this.icon,
    this.route = '/categories',
  });

  final String id;
  final String name;
  final IconData icon;
  final String route;
}

class ShopProductItem {
  const ShopProductItem({
    required this.id,
    required this.title,
    required this.priceLabel,
    required this.storeName,
    this.originalPriceLabel,
    this.discountPercent,
    this.rating = 4.8,
    this.soldCount = 0,
    this.imageUrl,
    this.isWishlisted = false,
  });

  final String id;
  final String title;
  final String priceLabel;
  final String storeName;
  final String? originalPriceLabel;
  final int? discountPercent;
  final double rating;
  final int soldCount;
  final String? imageUrl;
  final bool isWishlisted;
}

class ShopHomeData {
  const ShopHomeData({
    this.userName = 'Pembeli',
    this.memberTier = 'Member',
    this.walletBalance = 'Rp 0',
    this.coins = 0,
    this.cartCount = 0,
    this.unreadNotifications = 0,
    this.pendingOrdersCount = 0,
    this.activeAddressLabel = 'Pilih alamat pengiriman',
    this.banners = const [],
    this.categories = const [],
    this.flashSaleProducts = const [],
    this.recommendedProducts = const [],
  });

  final String userName;
  final String memberTier;
  final String walletBalance;
  final int coins;
  final int cartCount;
  final int unreadNotifications;
  final int pendingOrdersCount;
  final String activeAddressLabel;
  final List<ShopPromoBanner> banners;
  final List<ShopCategoryItem> categories;
  final List<ShopProductItem> flashSaleProducts;
  final List<ShopProductItem> recommendedProducts;

  ShopHomeData copyWith({
    String? userName,
    String? memberTier,
    String? walletBalance,
    int? coins,
    int? cartCount,
    int? unreadNotifications,
    int? pendingOrdersCount,
    String? activeAddressLabel,
    List<ShopPromoBanner>? banners,
    List<ShopCategoryItem>? categories,
    List<ShopProductItem>? flashSaleProducts,
    List<ShopProductItem>? recommendedProducts,
  }) {
    return ShopHomeData(
      userName: userName ?? this.userName,
      memberTier: memberTier ?? this.memberTier,
      walletBalance: walletBalance ?? this.walletBalance,
      coins: coins ?? this.coins,
      cartCount: cartCount ?? this.cartCount,
      unreadNotifications: unreadNotifications ?? this.unreadNotifications,
      pendingOrdersCount: pendingOrdersCount ?? this.pendingOrdersCount,
      activeAddressLabel: activeAddressLabel ?? this.activeAddressLabel,
      banners: banners ?? this.banners,
      categories: categories ?? this.categories,
      flashSaleProducts: flashSaleProducts ?? this.flashSaleProducts,
      recommendedProducts: recommendedProducts ?? this.recommendedProducts,
    );
  }
}
