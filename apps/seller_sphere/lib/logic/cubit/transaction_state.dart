// lib/logic/cubit/transaction_state.dart
import '../../models/transaction_models.dart';

class TransactionState {
  final List<SellerProductItem> catalog;
  final List<SellerOrderSummary> orders;
  final Map<String, CartEntry> cart;
  final String searchQuery;
  final bool isSubmitting;
  final String? feedbackMessage;
  final String? errorMessage;

  const TransactionState({
    this.catalog = const [],
    this.orders = const [],
    this.cart = const {},
    this.searchQuery = '',
    this.isSubmitting = false,
    this.feedbackMessage,
    this.errorMessage,
  });

  List<SellerProductItem> get filteredProducts {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return catalog;
    return catalog.where((item) {
      return item.name.toLowerCase().contains(q) ||
          item.sku.toLowerCase().contains(q) ||
          item.id.toLowerCase().contains(q);
    }).toList();
  }

  int get totalCartAmount =>
      cart.values.fold(0, (sum, entry) => sum + entry.subtotal);

  TransactionState copyWith({
    List<SellerProductItem>? catalog,
    List<SellerOrderSummary>? orders,
    Map<String, CartEntry>? cart,
    String? searchQuery,
    bool? isSubmitting,
    String? feedbackMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return TransactionState(
      catalog: catalog ?? this.catalog,
      orders: orders ?? this.orders,
      cart: cart ?? this.cart,
      searchQuery: searchQuery ?? this.searchQuery,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      feedbackMessage: clearMessages ? null : (feedbackMessage ?? this.feedbackMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}