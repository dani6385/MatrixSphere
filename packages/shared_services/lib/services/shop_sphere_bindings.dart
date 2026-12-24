class ShopSphereBindings {
  final String shopUid;
  final String? shopId;
  final String? sellerEmployeeId;
  final String? matrixEmployeeId;

  const ShopSphereBindings({
    required this.shopUid,
    this.shopId,
    this.sellerEmployeeId,
    this.matrixEmployeeId,
  });

  bool get hasMatrixAccess =>
      matrixEmployeeId != null && matrixEmployeeId!.trim().isNotEmpty;

  factory ShopSphereBindings.fromMap({
    required String shopUid,
    Map<String, dynamic>? userMap,
  }) {
    final map = userMap ?? const <String, dynamic>{};

    String? readNonEmpty(List<String> keys) {
      for (final key in keys) {
        final raw = map[key]?.toString().trim();
        if (raw != null && raw.isNotEmpty) return raw;
      }
      return null;
    }

    return ShopSphereBindings(
      shopUid: shopUid,
      shopId: readNonEmpty(['shopId', 'shop_id']),
      sellerEmployeeId: readNonEmpty([
        'sellerEmployeeId',
        'seller_employee_id',
      ]),
      matrixEmployeeId: readNonEmpty([
        'matrixEmployeeId',
        'matrix_employee_id',
      ]),
    );
  }
}
