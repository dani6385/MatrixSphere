import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../logic/cubit/transaction_cubit.dart';
import '../../../../logic/cubit/transaction_state.dart';
import 'order_tab_cards.dart';
import 'transaction_cart_summary_card.dart';
import 'transaction_product_catalog_card.dart';
import 'transaction_search_card.dart';

class TransactionBody extends StatelessWidget {
  final TabController tabController;
  final TextEditingController searchController;
  final TransactionState state;
  final String Function(int amount) formatCurrency;
  final VoidCallback onScanPressed;

  const TransactionBody({
    super.key,
    required this.tabController,
    required this.searchController,
    required this.state,
    required this.formatCurrency,
    required this.onScanPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      controller: tabController,
      children: [
        _TransactionTabContent(
          searchController: searchController,
          state: state,
          formatCurrency: formatCurrency,
          onScanPressed: onScanPressed,
        ),
        OrderTabCards(state: state, formatCurrency: formatCurrency),
      ],
    );
  }
}

class _TransactionTabContent extends StatelessWidget {
  final TextEditingController searchController;
  final TransactionState state;
  final String Function(int amount) formatCurrency;
  final VoidCallback onScanPressed;

  const _TransactionTabContent({
    required this.searchController,
    required this.state,
    required this.formatCurrency,
    required this.onScanPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TransactionCubit>();
    final bottomPad = MediaQuery.of(context).padding.bottom + 16;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 12, 12, bottomPad),
      child: Column(
        children: [
          TransactionSearchCard(
            controller: searchController,
            searchQuery: state.searchQuery,
            onChanged: cubit.updateSearchQuery,
            onClear: () {
              searchController.clear();
              cubit.updateSearchQuery('');
            },
            onScanPressed: onScanPressed,
          ),
          const SizedBox(height: 10),
          Expanded(
            flex: 3,
            child: TransactionProductCatalogCard(
              products: state.filteredProducts,
              formatCurrency: formatCurrency,
              onAddProduct: (product) => cubit.addProductToCart(product),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            flex: 2,
            child: TransactionCartSummaryCard(
              cartItems: state.cart.values.toList(),
              totalAmount: state.totalCartAmount,
              isSubmitting: state.isSubmitting,
              formatCurrency: formatCurrency,
              onUpdateQty: cubit.updateQty,
              onSubmit: cubit.submitTransaction,
            ),
          ),
        ],
      ),
    );
  }
}
