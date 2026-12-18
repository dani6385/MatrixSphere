enum MatrixManagementRole {
  superAdmin('super_admin', 'Super Admin'),
  admin('admin', 'Admin'),
  operationsAdmin('operations_admin', 'Admin Operasional'),
  complianceHr('compliance_hr', 'Compliance & HR'),
  financeAuditor('finance_auditor', 'Keuangan & Audit'),
  technician('technician', 'Teknisi & Lapangan'),
  matrixStaff('matrix_staff', 'Matrix Staff'),
  viewer('viewer', 'Viewer');

  final String key;
  final String label;

  const MatrixManagementRole(this.key, this.label);

  static MatrixManagementRole fromRaw(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final role in MatrixManagementRole.values) {
      if (role.key == normalized || role.name.toLowerCase() == normalized) {
        return role;
      }
    }

    switch (normalized) {
      case 'ops':
      case 'ops_admin':
      case 'operational_admin':
        return MatrixManagementRole.operationsAdmin;
      case 'hr':
      case 'compliance':
      case 'hr_compliance':
        return MatrixManagementRole.complianceHr;
      case 'finance':
      case 'auditor':
      case 'audit':
        return MatrixManagementRole.financeAuditor;
      case 'tech':
      case 'field':
      case 'engineer':
        return MatrixManagementRole.technician;
      case 'staff':
        return MatrixManagementRole.matrixStaff;
      default:
        return MatrixManagementRole.matrixStaff;
    }
  }
}

enum SellerApprovalStatus {
  pending('pending', 'Menunggu'),
  approved('approved', 'Disetujui'),
  rejected('rejected', 'Ditolak'),
  revoked('revoked', 'Dicabut');

  final String key;
  final String label;

  const SellerApprovalStatus(this.key, this.label);

  static SellerApprovalStatus fromRaw(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final status in SellerApprovalStatus.values) {
      if (status.key == normalized || status.name.toLowerCase() == normalized) {
        return status;
      }
    }
    return SellerApprovalStatus.pending;
  }
}

class ManagementRolePolicy {
  final MatrixManagementRole actorRole;
  final bool canApproveSeller;
  final bool canRevokeSeller;
  final bool canEditMatrixMembership;
  final bool canEditCompanyProfile;
  final bool canAccessMonitor;
  final bool canExportTelemetry;

  const ManagementRolePolicy({
    required this.actorRole,
    required this.canApproveSeller,
    required this.canRevokeSeller,
    required this.canEditMatrixMembership,
    this.canEditCompanyProfile = false,
    this.canAccessMonitor = false,
    required this.canExportTelemetry,
  });

  factory ManagementRolePolicy.fromRole(MatrixManagementRole role) {
    switch (role) {
      case MatrixManagementRole.superAdmin:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.superAdmin,
          canApproveSeller: true,
          canRevokeSeller: true,
          canEditMatrixMembership: true,
          canEditCompanyProfile: true,
          canAccessMonitor: true,
          canExportTelemetry: true,
        );
      case MatrixManagementRole.admin:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.admin,
          canApproveSeller: true,
          canRevokeSeller: true,
          canEditMatrixMembership: false,
          canEditCompanyProfile: true,
          canAccessMonitor: true,
          canExportTelemetry: true,
        );
      case MatrixManagementRole.operationsAdmin:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.operationsAdmin,
          canApproveSeller: true,
          canRevokeSeller: false,
          canEditMatrixMembership: false,
          canEditCompanyProfile: false,
          canAccessMonitor: true,
          canExportTelemetry: true,
        );
      case MatrixManagementRole.complianceHr:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.complianceHr,
          canApproveSeller: true,
          canRevokeSeller: true,
          canEditMatrixMembership: false,
          canEditCompanyProfile: false,
          canAccessMonitor: false,
          canExportTelemetry: false,
        );
      case MatrixManagementRole.financeAuditor:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.financeAuditor,
          canApproveSeller: false,
          canRevokeSeller: false,
          canEditMatrixMembership: false,
          canEditCompanyProfile: false,
          canAccessMonitor: false,
          canExportTelemetry: true,
        );
      case MatrixManagementRole.technician:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.technician,
          canApproveSeller: false,
          canRevokeSeller: false,
          canEditMatrixMembership: false,
          canEditCompanyProfile: false,
          canAccessMonitor: true,
          canExportTelemetry: true,
        );
      case MatrixManagementRole.matrixStaff:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.matrixStaff,
          canApproveSeller: false,
          canRevokeSeller: false,
          canEditMatrixMembership: false,
          canEditCompanyProfile: false,
          canAccessMonitor: false,
          canExportTelemetry: false,
        );
      case MatrixManagementRole.viewer:
        return const ManagementRolePolicy(
          actorRole: MatrixManagementRole.viewer,
          canApproveSeller: false,
          canRevokeSeller: false,
          canEditMatrixMembership: false,
          canEditCompanyProfile: false,
          canAccessMonitor: false,
          canExportTelemetry: false,
        );
    }
  }
}
