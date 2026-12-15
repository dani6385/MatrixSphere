// matrixsphere/apps/seller_sphere/lib/peresentation/screens/transactions/seller_transaction_screen.dart
import 'package:flutter/material.dart';

import 'widgets/transaction_appbar.dart';
import 'widgets/transaction_body.dart';
import 'widgets/transaction_end_drawer.dart';
import 'widgets/transaction_main_drawer.dart';

class SellerTransactionScreen extends StatefulWidget {
  const SellerTransactionScreen({super.key});

  @override
  State<SellerTransactionScreen> createState() =>
      _SellerTransactionScreenState();
}

class _SellerTransactionScreenState extends State<SellerTransactionScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: TransactionAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: TransactionMainDrawer(),
      endDrawer: TransactionEndDrawer(),
      body: TransactionBody(),
    );
  }
}
