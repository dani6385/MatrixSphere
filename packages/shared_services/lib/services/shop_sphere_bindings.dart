class ShopSphereBindings {
  final String shopUid;
  final String? shopId;
  final String? sellerEmployeeId;
  final String? matrixEmployeeId;
  final String? email;

  const ShopSphereBindings({
    required this.shopUid,
    this.shopId,
    this.sellerEmployeeId,
    this.matrixEmployeeId,
    this.email,
  });

  bool get hasMatrixAccess =>
      matrixEmployeeId != null && matrixEmployeeId!.trim().isNotEmpty;

  factory ShopSphereBindings.fromMap({
    required String shopUid,
    Map<dynamic, dynamic>? userMap,
  }) {
    final bindings = (userMap?['bindings'] as Map?) ?? const {};
    final profile = (userMap?['profile'] as Map?) ?? const {};

    String? readString(Map source, String key) {
      final raw = source[key];
      if (raw == null) return null;
      final value = raw.toString().trim();
      return value.isEmpty ? null : value;
    }

    return ShopSphereBindings(
      shopUid: shopUid,
      shopId: readString(bindings, 'shopId'),
      sellerEmployeeId: readString(bindings, 'sellerEmployeeId'),
      matrixEmployeeId: readString(bindings, 'matrixEmployeeId'),
      email: readString(profile, 'email'),
    );
  }
}
