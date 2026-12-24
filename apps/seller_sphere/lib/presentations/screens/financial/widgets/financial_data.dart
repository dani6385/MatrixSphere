import 'package:flutter/material.dart';

enum FinancialGranularity { monthly, yearly }

@immutable
class FinancialPeriodPoint {
  final String label; // misal: 'Jul', 'Agt', 'Sep' atau '2024', '2025', '2026'
  final double revenue; // Pendapatan
  final double salaryExpense; // Pengeluaran gaji
  final double operationalExpense; // Operasional & lapangan
  final double infrastructureExpense; // Telemetri, LAN/FO, server
  final double taxAndOtherExpense; // Pajak & lain-lain

  const FinancialPeriodPoint({
    required this.label,
    required this.revenue,
    required this.salaryExpense,
    required this.operationalExpense,
    required this.infrastructureExpense,
    required this.taxAndOtherExpense,
  });

  double get totalExpense =>
      salaryExpense +
      operationalExpense +
      infrastructureExpense +
      taxAndOtherExpense;

  double get netProfit => revenue - totalExpense;

  FinancialPeriodPoint copyWith({
    String? label,
    double? revenue,
    double? salaryExpense,
    double? operationalExpense,
    double? infrastructureExpense,
    double? taxAndOtherExpense,
  }) {
    return FinancialPeriodPoint(
      label: label ?? this.label,
      revenue: revenue ?? this.revenue,
      salaryExpense: salaryExpense ?? this.salaryExpense,
      operationalExpense: operationalExpense ?? this.operationalExpense,
      infrastructureExpense:
          infrastructureExpense ?? this.infrastructureExpense,
      taxAndOtherExpense: taxAndOtherExpense ?? this.taxAndOtherExpense,
    );
  }
}

@immutable
class FinancialCompanyDrawer {
  final String name;
  final String subtitle;
  final String bannerUrl;
  final String photoUrl;

  const FinancialCompanyDrawer({
    required this.name,
    required this.subtitle,
    required this.bannerUrl,
    required this.photoUrl,
  });
}

@immutable
class FinancialUserDrawer {
  final String name;
  final String roleLabel;
  final String email;
  final String bannerUrl;
  final String photoUrl;
  final bool isOnline;

  const FinancialUserDrawer({
    required this.name,
    required this.roleLabel,
    required this.email,
    required this.bannerUrl,
    required this.photoUrl,
    this.isOnline = true,
  });
}
