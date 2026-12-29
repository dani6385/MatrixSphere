import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';

/// Hasil parsing payload QR / barcode produk.
class ScannedProductQr {
  final String? shopId;
  final String productId;
  final String? name;
  final int? price;
  final String? imageUrl;

  const ScannedProductQr({
    this.shopId,
    required this.productId,
    this.name,
    this.price,
    this.imageUrl,
  });
}

/// Mem-parse payload QR/barcode produk dari berbagai format:
/// - JSON: `{"shopId":"...","productId":"...","sku":"...","name":"...","price":10000}`
/// - Delimiter `:`: `shopId:productId`
/// - Teks polos: `productId` atau `sku`
ScannedProductQr? parseScannedProductQr(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map) {
      final productId =
          (decoded['productId'] ?? decoded['id'] ?? decoded['sku'] ?? '')
              .toString()
              .trim();
      if (productId.isEmpty) return null;

      final shopId = (decoded['shopId'] ?? decoded['shop_id'] ?? '')
          .toString()
          .trim();
      final rawPrice = decoded['price'];
      final price = rawPrice is int
          ? rawPrice
          : rawPrice is num
          ? rawPrice.toInt()
          : int.tryParse(rawPrice?.toString() ?? '');

      return ScannedProductQr(
        shopId: shopId.isEmpty ? null : shopId,
        productId: productId,
        name: decoded['name']?.toString().trim(),
        price: price,
        imageUrl: (decoded['imageUrl'] ?? decoded['photoUrl'])
            ?.toString()
            .trim(),
      );
    }
  } catch (_) {
    // Bukan JSON: lanjut cek format "shopId:productId" atau kode polos.
  }

  if (trimmed.contains(':')) {
    final parts = trimmed.split(':');
    if (parts.length >= 2) {
      final shopId = parts[0].trim();
      final productId = parts.sublist(1).join(':').trim();
      if (productId.isNotEmpty) {
        return ScannedProductQr(
          shopId: shopId.isEmpty ? null : shopId,
          productId: productId,
        );
      }
    }
  }

  return ScannedProductQr(productId: trimmed);
}

/// Mengelola generasi inisialisasi, status dispose, antrean operasi,
/// dan pelepasan CameraController yang aman dari race condition CameraX.
class CameraLifecycleGuard {
  int _generation = 0;
  bool _isDisposed = false;
  Future<void> _queue = Future<void>.value();

  bool get isDisposed => _isDisposed;
  int get currentGeneration => _generation;

  int nextGeneration() => ++_generation;

  bool isCurrentGeneration(int generation) =>
      !_isDisposed && generation == _generation;

  void markDisposing() {
    _isDisposed = true;
    _generation++;
  }

  Future<T> enqueue<T>(Future<T> Function() operation) {
    final completer = Completer<T>();

    _queue = _queue
        .then((_) async {
          try {
            final result = await operation();
            if (!completer.isCompleted) {
              completer.complete(result);
            }
          } catch (error, stackTrace) {
            if (!completer.isCompleted) {
              completer.completeError(error, stackTrace);
            }
          }
        })
        .catchError((_) {});

    return completer.future;
  }

  Future<void> disposeSafely(CameraController? controller) async {
    if (controller == null) return;
    try {
      if (!controller.value.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
      await controller.dispose();
    } catch (_) {
      // Abaikan IllegalStateException saat surface CameraX belum siap/sudah dilepas.
    }
  }

  Future<void> enqueueDispose(CameraController? controller) {
    if (controller == null) return Future<void>.value();
    return enqueue(() => disposeSafely(controller));
  }
}
