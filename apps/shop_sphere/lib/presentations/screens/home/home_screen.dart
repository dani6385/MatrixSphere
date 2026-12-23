import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

import 'data/home_data.dart';
import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatelessWidget {
  final ShopHomeData data;
  final String? currentUid;
  final SellerCompanyInfo? sellerCompany;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onLogout;

  const HomeScreen({
    super.key,
    this.data = const ShopHomeData(),
    this.currentUid,
    this.sellerCompany,
    this.onRefresh,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
        addressLabel: data.activeAddressLabel,
        cartCount: data.cartCount,
        unreadNotifications: data.unreadNotifications,
        onAddressTap: () => AppNavigation.pushToAddresses(context),
        onCartTap: () => context.push('/cart'),
        onNotificationTap: () => context.push('/notifications'),
        onSearchTap: () => context.push('/search'),
      ),
      drawerEnableOpenDragGesture: false,
      drawer: HomeMainDrawer(
        currentUid: currentUid,
        sellerCompany: sellerCompany,
      ),
      endDrawerEnableOpenDragGesture: false,
      endDrawer: HomeEndDrawer(
        userName: data.userName,
        memberTier: data.memberTier,
        walletBalance: data.walletBalance,
        coins: data.coins,
        pendingOrdersCount: data.pendingOrdersCount,
      ),
      body: HomeBody(
        data: data,
        onPullRefresh: onRefresh,
        onWalletTap: () => AppNavigation.pushToWallet(context),
        onOrdersTap: () => AppNavigation.pushToOrders(context),
        onSeeAllCategories: () => AppNavigation.pushToCategory(context),
        onSeeAllFlashSale: () => AppNavigation.pushToPromos(context),
      ),
    );
  }
}
