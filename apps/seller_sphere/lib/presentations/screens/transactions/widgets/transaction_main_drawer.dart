// matrixsphere/apps/seller_sphere/lib/peresentation/screens/transactions/widgets/transaction_main_drawer.dart
import 'package:flutter/material.dart';

class TransactionMainDrawer extends StatelessWidget {
  const TransactionMainDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: const [
          DrawerHeader(
            child: Text('Main Menu'),
          ),
        ],
      ),
    );
  }
}