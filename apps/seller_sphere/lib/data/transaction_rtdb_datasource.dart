import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_services/shared_services.dart';
import '../models/transaction_models.dart';

class TransactionRtdbDatasource {
  static const String _appKey = 'seller_sphere';
  static const String _appTitle = 'Seller Sphere';
  static const String _packageName = 'com.seller.sphere';

  final DatabaseReference _db;

  TransactionRtdbDatasource({DatabaseReference? db})
      : _db = db ?? FirebaseDatabase.instance.ref();

  Stream<List<SellerProductItem>> watchProducts(String sellerId) {
    final path = 'seller_products/$sellerId';
    return _db
        .child(path)
        .onValue
        .map((event) {
          final raw = event.snapshot.value;
          if (raw is! Map) return <SellerProductItem>[];

          final list = <SellerProductItem>[];
          raw.forEach((key, value) {
            if (value is Map) {
              list.add(SellerProductItem.fromMap(key.toString(), value));
            }
          });
          return list;
        })
        .transform(
          StreamTransformer<List<SellerProductItem>,
              List<SellerProductItem>>.fromHandlers(
            handleError: (
              Object error,
              StackTrace stack,
              EventSink<List<SellerProductItem>> sink,
            ) {
              final isPermissionDenied =
                  error.toString().toLowerCase().contains('permission-denied');
              unawaited(
                reportAppError(
                  crashlytics: crashlyticsService,
                  rtdb: crashReportRtdbService,
                  appKey: _appKey,
                  appTitle: _appTitle,
                  packageName: _packageName,
                  error: error,
                  stackTrace: stack,
                  reason: isPermissionDenied
                      ? 'rtdb_permission_denied_watch_products'
                      : 'rtdb_watch_products_failed',
                  information: [
                    'datasource: TransactionRtdbDatasource',
                    'path: $path',
                    'sellerId: $sellerId',
                  ],
                ),
              );
              sink.addError(error, stack);
            },
          ),
        );
  }

  Stream<List<SellerOrderSummary>> watchOrders(String sellerId) {
    final path = 'seller_orders/$sellerId';
    return _db
        .child(path)
        .onValue
        .map((event) {
          final raw = event.snapshot.value;
          if (raw is! Map) return <SellerOrderSummary>[];

          final list = <SellerOrderSummary>[];
          raw.forEach((key, value) {
            if (value is Map) {
              list.add(SellerOrderSummary.fromMap(key.toString(), value));
            }
          });
          return list;
        })
        .transform(
          StreamTransformer<List<SellerOrderSummary>,
              List<SellerOrderSummary>>.fromHandlers(
            handleError: (
              Object error,
              StackTrace stack,
              EventSink<List<SellerOrderSummary>> sink,
            ) {
              final isPermissionDenied =
                  error.toString().toLowerCase().contains('permission-denied');
              unawaited(
                reportAppError(
                  crashlytics: crashlyticsService,
                  rtdb: crashReportRtdbService,
                  appKey: _appKey,
                  appTitle: _appTitle,
                  packageName: _packageName,
                  error: error,
                  stackTrace: stack,
                  reason: isPermissionDenied
                      ? 'rtdb_permission_denied_watch_orders'
                      : 'rtdb_watch_orders_failed',
                  information: [
                    'datasource: TransactionRtdbDatasource',
                    'path: $path',
                    'sellerId: $sellerId',
                  ],
                ),
              );
              sink.addError(error, stack);
            },
          ),
        );
  }

  Future<void> saveTransaction({
    required String sellerId,
    required List<CartEntry> items,
  }) async {
    if (items.isEmpty) {
      throw Exception('Keranjang transaksi masih kosong.');
    }

    final totalAmount = items.fold<int>(0, (sum, e) => sum + e.subtotal);
    final itemCount = items.fold<int>(0, (sum, e) => sum + e.qty);
    try {
      final txRef = _db.child('seller_transactions/$sellerId').push();
      await txRef.set({
        'createdAt': ServerValue.timestamp,
        'totalAmount': totalAmount,
        'itemCount': itemCount,
        'items': {
          for (final entry in items)
            entry.product.id: {
              'sku': entry.product.sku,
              'name': entry.product.name,
              'price': entry.product.price,
              'qty': entry.qty,
              'subtotal': entry.subtotal,
            },
        },
      });
    } catch (e, stack) {
      final isPermissionDenied =
          e.toString().toLowerCase().contains('permission-denied');
      await reportAppError(
        crashlytics: crashlyticsService,
        rtdb: crashReportRtdbService,
        appKey: _appKey,
        appTitle: _appTitle,
        packageName: _packageName,
        error: e,
        stackTrace: stack,
        reason: isPermissionDenied
            ? 'rtdb_permission_denied_save_transaction'
            : 'rtdb_save_transaction_failed',
        information: [
          'path: seller_transactions/$sellerId',
          'sellerId: $sellerId',
          'itemCount: $itemCount',
          'totalAmount: $totalAmount',
        ],
      );
      rethrow;
    }

    // Update stok tiap produk
    for (final entry in items) {
      final stockPath = 'seller_products/$sellerId/${entry.product.id}/stock';
      try {
        final stockRef = _db.child(stockPath);
        await stockRef.runTransaction((current) {
          final currentStock =
              (current as num?)?.toInt() ?? entry.product.stock;
          final nextStock = currentStock - entry.qty;
          return Transaction.success(nextStock < 0 ? 0 : nextStock);
        });
      } catch (e, stack) {
        final isPermissionDenied =
            e.toString().toLowerCase().contains('permission-denied');
        await reportAppError(
          crashlytics: crashlyticsService,
          rtdb: crashReportRtdbService,
          appKey: _appKey,
          appTitle: _appTitle,
          packageName: _packageName,
          error: e,
          stackTrace: stack,
          reason: isPermissionDenied
              ? 'rtdb_permission_denied_update_stock'
              : 'rtdb_update_stock_failed',
          information: [
            'path: $stockPath',
            'sellerId: $sellerId',
            'productId: ${entry.product.id}',
            'qty: ${entry.qty}',
          ],
        );
        rethrow;
      }
    }
  }
}