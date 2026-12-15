import 'division_permissions.dart';

class DivisionAccessProfile {
  final String uid;
  final Set<String> divisions;
  final Map<String, bool> permissions;
  final bool isActive;

  const DivisionAccessProfile({
    required this.uid,
    this.divisions = const {},
    this.permissions = const {},
    this.isActive = false,
  });

  bool isInDivision(String division) =>
      isActive && divisions.contains(division.trim().toLowerCase());

  bool hasPermission(String permissionKey) =>
      isActive && (permissions[permissionKey] == true);

  bool get canFixApplication =>
      isInDivision(MatrixDivisions.applicationTroubleshoot) ||
      hasPermission(DivisionPermissionKeys.appFix);

  bool get canApproveInvestigation =>
      isInDivision(MatrixDivisions.investigasi) ||
      hasPermission(DivisionPermissionKeys.issueApprove);

  bool get canDeleteTelemetry =>
      isInDivision(MatrixDivisions.it) ||
      hasPermission(DivisionPermissionKeys.telemetryDelete);
}