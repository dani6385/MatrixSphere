import 'dart:math';

class EcosystemIdGenerator {
  static final Random _rng = Random.secure();

  static String _randomCode({int length = 4}) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(
      length,
      (_) => chars[_rng.nextInt(chars.length)],
    ).join();
  }

  static String _dateStamp() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// Menghasilkan shopId otomatis berdasarkan appKey (misal: 'seller_sphere').
  static String generateShopId({required String appKey, int? sequence}) {
    final cleanKey = appKey.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final seqPart = sequence != null
        ? sequence.toString().padLeft(4, '0')
        : _randomCode(length: 5);
    return 'shop_${cleanKey}_${_dateStamp()}_$seqPart';
  }

  /// Menghasilkan employeeId otomatis yang terikat ke domain appKey.
  /// - Untuk 'matrix_sphere' -> awalan MTX_MATRIX_SPHERE_...
  /// - Untuk 'seller_sphere' -> awalan EMP_SELLER_SPHERE_...
  static String generateEmployeeId({
    required String appKey,
    int? sequence,
  }) {
    final normalized = appKey.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), '_');
    final prefix = normalized.contains('MATRIX') ? 'MTX' : 'EMP';
    final seqPart = sequence != null
        ? sequence.toString().padLeft(4, '0')
        : _randomCode(length: 5);
    return '${prefix}_${normalized}_${_dateStamp()}_$seqPart';
  }
}