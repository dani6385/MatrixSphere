// packages/shared_services/lib/policies/portal_access_policy.dart


import 'package:shared_services/firebase/app_telemetry_service.dart';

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

  bool get hasShopOwnership => isShopOwner || (shopId != null && shopId!.trim().isNotEmpty);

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
