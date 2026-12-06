import 'package:flutter/material.dart';
import '../../../../logic/cubit/transaction_state.dart';

class OrderTabCards extends StatelessWidget {
  final TransactionState state;
  final String Function(int amount) formatCurrency;

  const OrderTabCards({
    super.key,
    required this.state,
    required this.formatCurrency,
  });

  @override
  Widget build(BuildContext context) {
    if (state.orders.isEmpty) {
      return const Center(child: Text('Belum ada order masuk.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: state.orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = state.orders[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: ListTile(
            title: Text(
              '${order.orderId} • ${order.buyerName}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${order.itemCount} item • Status: ${order.status}'),
            trailing: Text(
              'Rp ${formatCurrency(order.totalAmount)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
      },
    );
  }
}