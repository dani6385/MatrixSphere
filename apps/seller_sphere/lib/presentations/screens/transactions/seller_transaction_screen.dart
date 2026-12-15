// matrixsphere/apps/seller_sphere/lib/peresentation/screens/transactions/seller_transaction_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/transaction_appbar.dart';
import 'widgets/transaction_body.dart';
import 'widgets/transaction_end_drawer.dart';
import 'widgets/transaction_main_drawer.dart';

class SellerTransactionScreen extends StatefulWidget {
  final String? sellerId;
  final String? sellerName;
  final VoidCallback? onOpenSettings;

  const SellerTransactionScreen({
    super.key,
    this.sellerId,
    this.sellerName,
    this.onOpenSettings,
  });

  @override
  State<SellerTransactionScreen> createState() =>
      _SellerTransactionScreenState();
}

class _SellerTransactionScreenState extends State<SellerTransactionScreen> {
  String _resolvedSellerId() {
    final explicitId = widget.sellerId?.trim();
    if (explicitId != null && explicitId.isNotEmpty) {
      return explicitId;
    }
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  void _openProductScreen() {
    final activeSellerId = _resolvedSellerId();
    crashlyticsService.log(
      'Buka Product dari Seller (sellerId: $activeSellerId)',
    );
    AppNavigation.pushToProduct(context);
  }

  @override
  Widget build(BuildContext context) {
    final activeSellerId = _resolvedSellerId();
    final bottomSafePadding = MediaQuery.of(context).padding.bottom + 88;

    return Scaffold(
      appBar: const TransactionAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: TransactionMainDrawer(
        sellerId: activeSellerId,
        sellerName: widget.sellerName,
        onOpenProduct: _openProductScreen,
        onOpenSettings: widget.onOpenSettings,
      ),
      endDrawer: const TransactionEndDrawer(),
      body: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        child: TransactionBody(bottomSafePadding: bottomSafePadding),
      ),
    );
  }
}
