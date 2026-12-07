// lib/logic/cubit/transaction_cubit.dart
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_services/shared_services.dart';
import '../../data/transaction_rtdb_datasource.dart';
import '../../models/transaction_models.dart';
import 'transaction_state.dart';

class TransactionCubit extends Cubit<TransactionState> {
  final TransactionRtdbDatasource _datasource;
  final String _sellerId;

  StreamSubscription<List<SellerProductItem>>? _productsSub;
  StreamSubscription<List<SellerOrderSummary>>? _ordersSub;

  TransactionCubit({
    required this._datasource,
    required this._sellerId,
  })  : super(const TransactionState());

  void startListening() {
    _productsSub?.cancel();
    _ordersSub?.cancel();

    _productsSub = _datasource.watchProducts(_sellerId).listen(
      (products) => emit(state.copyWith(catalog: products, clearMessages: true)),
      onError: (Object e, StackTrace stack) {
        final isPermissionDenied =
            e.toString().toLowerCase().contains('permission-denied');
        unawaited(
          crashlyticsService.recordError(
            e,
            stack,
            reason: isPermissionDenied
                ? 'rtdb_permission_denied_watch_products'
                : 'rtdb_watch_products_failed',
            information: [
              'cubit: TransactionCubit',
              'sellerId: $_sellerId',
            ],
          ),
        );
        emit(state.copyWith(errorMessage: 'Gagal memuat produk: $e'));
      },
    );

    _ordersSub = _datasource.watchOrders(_sellerId).listen(
      (orders) => emit(state.copyWith(orders: orders, clearMessages: true)),
      onError: (Object e, StackTrace stack) {
        final isPermissionDenied =
            e.toString().toLowerCase().contains('permission-denied');
        unawaited(
          crashlyticsService.recordError(
            e,
            stack,
            reason: isPermissionDenied
                ? 'rtdb_permission_denied_watch_orders'
                : 'rtdb_watch_orders_failed',
            information: [
              'cubit: TransactionCubit',
              'sellerId: $_sellerId',
            ],
          ),
        );
        emit(state.copyWith(errorMessage: 'Gagal memuat order: $e'));
      },
    );
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query, clearMessages: true));
  }

  void addProductToCart(SellerProductItem product) {
    final nextCart = Map<String, CartEntry>.from(state.cart);
    final existing = nextCart[product.id];

    if (existing != null) {
      if (existing.qty < product.stock) {
        nextCart[product.id] = existing.copyWith(qty: existing.qty + 1);
      } else {
        emit(state.copyWith(
          errorMessage: 'Stok ${product.name} sudah mencapai batas (${product.stock}).',
        ));
        return;
      }
    } else {
      if (product.stock <= 0) {
        emit(state.copyWith(errorMessage: 'Stok ${product.name} habis.'));
        return;
      }
      nextCart[product.id] = CartEntry(product: product, qty: 1);
    }

    emit(state.copyWith(
      cart: nextCart,
      feedbackMessage: 'Ditambahkan: ${product.name}',
      errorMessage: null,
    ));
  }

  void addProductByScanCode(String code) {
    final trimmed = code.trim().toLowerCase();
    if (trimmed.isEmpty) return;

    for (final item in state.catalog) {
      if (item.sku.toLowerCase() == trimmed || item.id.toLowerCase() == trimmed) {
        addProductToCart(item);
        return;
      }
    }

    emit(state.copyWith(
      errorMessage: 'Produk dengan kode "$code" tidak ditemukan.',
    ));
  }

  void updateQty(String productId, int delta) {
    final nextCart = Map<String, CartEntry>.from(state.cart);
    final entry = nextCart[productId];
    if (entry == null) return;

    final nextQty = entry.qty + delta;
    if (nextQty <= 0) {
      nextCart.remove(productId);
    } else if (nextQty <= entry.product.stock) {
      nextCart[productId] = entry.copyWith(qty: nextQty);
    } else {
      emit(state.copyWith(errorMessage: 'Maksimal stok ${entry.product.stock}.'));
      return;
    }

    emit(state.copyWith(cart: nextCart, clearMessages: true));
  }

  Future<void> submitTransaction() async {
    final items = state.cart.values.toList();
    if (items.isEmpty) {
      emit(state.copyWith(
        errorMessage: 'Pilih atau scan minimal 1 produk terlebih dahulu.',
      ));
      return;
    }

    emit(state.copyWith(isSubmitting: true, clearMessages: true));
    try {
      await _datasource.saveTransaction(sellerId: _sellerId, items: items);
      emit(state.copyWith(
        isSubmitting: false,
        cart: const {},
        searchQuery: '',
        feedbackMessage: 'Transaksi berhasil disimpan ke Realtime Database.',
      ));
    } catch (e, stack) {
      final isPermissionDenied =
          e.toString().toLowerCase().contains('permission-denied');
      await crashlyticsService.recordError(
        e,
        stack,
        reason: isPermissionDenied
            ? 'rtdb_permission_denied_submit_transaction'
            : 'rtdb_submit_transaction_failed',
        information: [
          'cubit: TransactionCubit',
          'sellerId: $_sellerId',
          'itemCount: ${items.length}',
        ],
      );
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: 'Gagal menyimpan transaksi: $e',
      ));
    }
  }

  void clearMessages() {
    emit(state.copyWith(clearMessages: true));
  }

  @override
  Future<void> close() {
    _productsSub?.cancel();
    _ordersSub?.cancel();
    return super.close();
  }
}