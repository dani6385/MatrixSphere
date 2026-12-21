// packages/shared_services/lib/policies/portal_access_policy.dart

import 'package:shared_services/services/unified_services.dart';

class PortalAccessPolicy {
  final MatrixAppSource appSource;
  final bool isOwner;
  final bool isShopOwner;
  final bool isSellerWorker;
  final String? shopId;

  const PortalAccessPolicy({
    required this.appSource,
    this.isOwner = false,
    this.isShopOwner = false,
    this.isSellerWorker = false,
    this.shopId,
  });

  bool get isShopPortal => appSource == MatrixAppSource.shopSphere;

  bool get isOrganizationPortal =>
      appSource == MatrixAppSource.matrixSphere ||
      appSource == MatrixAppSource.sellerSphere;

  bool get hasShopOwnership =>
      isShopOwner || (shopId != null && shopId!.trim().isNotEmpty);

  /// Edit biodata pribadi, email, telepon, bio, foto, dan banner (khusus Shop Sphere).
  bool get canEditPersonalProfile => isShopPortal;

  /// Edit role/divisi anggota pada konteks organisasi.
  bool get canEditOrganizationMembers =>
      isOrganizationPortal && (isOwner || hasShopOwnership);

  /// Akses dan edit profil perusahaan / toko.
  bool get canEditCompanyProfile =>
      isOrganizationPortal && (isOwner || hasShopOwnership);

  /// Hak ekspor telemetri layar/modul.
  bool get canExportTelemetry =>
      appSource == MatrixAppSource.matrixSphere || isOwner;
}

extension PortalAccessPolicyRouterX on PortalAccessPolicy {
  static PortalAccessPolicy resolveFromState(
    Object? extra, {
    MatrixAppSource fallbackApp = MatrixAppSource.matrixSphere,
    bool isOwner = false,
    bool isShopOwner = false,
    bool isSellerWorker = false,
    String? shopId,
  }) {
    if (extra is PortalAccessPolicy) {
      return extra;
    }
    return PortalAccessPolicy(
      appSource: fallbackApp,
      isOwner: isOwner,
      isShopOwner: isShopOwner,
      isSellerWorker: isSellerWorker,
      shopId: shopId,
    );
  }
}

class MatrixPortalConfig {
  MatrixPortalConfig._();

  static PortalAccessPolicy? _lockedPolicy;

  static void lock(PortalAccessPolicy policy) {
    _lockedPolicy = policy;
  }

  static PortalAccessPolicy resolve({Object? extra}) {
    if (_lockedPolicy != null) return _lockedPolicy!;
    return PortalAccessPolicyRouterX.resolveFromState(extra);
  }
}
