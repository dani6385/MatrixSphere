import 'package:flutter/material.dart';

enum TopupPaymentMethod {
  qris,
  virtualAccount,
  eWallet,
  voucherMikrotik,
}

class TopupPackage {
  const TopupPackage({
    required this.id,
    required this.title,
    required this.amountIdr,
    required this.quotaLabel,
    required this.validityLabel,
    this.bonusLabel,
    this.isPopular = false,
  });

  final String id;
  final String title;
  final int amountIdr;
  final String quotaLabel;
  final String validityLabel;
  final String? bonusLabel;
  final bool isPopular;
}

class TopupSellerDrawer {
  const TopupSellerDrawer({
    required this.storeName,
    required this.subtitle,
    this.bannerUrl,
    this.photoUrl,
    this.bannerAsset,
    this.photoAsset,
    this.isOnline = true,
  });

  final String storeName;
  final String subtitle;
  final String? bannerUrl;
  final String? photoUrl;
  final String? bannerAsset;
  final String? photoAsset;
  final bool isOnline;
}

class TopupUserDrawer {
  const TopupUserDrawer({
    required this.fullName,
    required this.email,
    required this.balanceIdr,
    this.roleLabel = 'Client Connect User',
    this.bannerUrl,
    this.photoUrl,
    this.bannerAsset,
    this.photoAsset,
  });

  final String fullName;
  final String email;
  final int balanceIdr;
  final String roleLabel;
  final String? bannerUrl;
  final String? photoUrl;
  final String? bannerAsset;
  final String? photoAsset;
}

class TopupDummyData {
  static const packages = <TopupPackage>[
    TopupPackage(
      id: 'pkg_10k',
      title: 'Paket Harian',
      amountIdr: 10000,
      quotaLabel: '5 GB',
      validityLabel: '24 Jam',
    ),
    TopupPackage(
      id: 'pkg_25k',
      title: 'Paket Mingguan',
      amountIdr: 25000,
      quotaLabel: '20 GB',
      validityLabel: '7 Hari',
      bonusLabel: '+2 GB Bonus',
      isPopular: true,
    ),
    TopupPackage(
      id: 'pkg_50k',
      title: 'Paket Bulanan',
      amountIdr: 50000,
      quotaLabel: '60 GB',
      validityLabel: '30 Hari',
      bonusLabel: '+5 GB Bonus',
    ),
    TopupPackage(
      id: 'pkg_100k',
      title: 'Paket Pro Hotspot',
      amountIdr: 100000,
      quotaLabel: 'Unlimited FUP',
      validityLabel: '30 Hari',
    ),
  ];

  static const seller = TopupSellerDrawer(
    storeName: 'RumahOnline Hotspot',
    subtitle: 'MikroTik Billing & Client Connect',
    isOnline: true,
  );

  static const user = TopupUserDrawer(
    fullName: 'Dani Nurjaman',
    email: 'dani@clientconnect.local',
    balanceIdr: 35000,
    roleLabel: 'Client Connect User',
  );
}

String formatRupiah(int value) {
  final str = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
    buf.write(str[i]);
  }
  return 'Rp ${buf.toString()}';
}

IconData paymentMethodIcon(TopupPaymentMethod method) {
  return switch (method) {
    TopupPaymentMethod.qris => Icons.qr_code_2_rounded,
    TopupPaymentMethod.virtualAccount => Icons.account_balance_rounded,
    TopupPaymentMethod.eWallet => Icons.account_balance_wallet_rounded,
    TopupPaymentMethod.voucherMikrotik => Icons.confirmation_number_outlined,
  };
}

String paymentMethodLabel(TopupPaymentMethod method) {
  return switch (method) {
    TopupPaymentMethod.qris => 'QRIS Instan',
    TopupPaymentMethod.virtualAccount => 'Transfer / VA',
    TopupPaymentMethod.eWallet => 'E-Wallet',
    TopupPaymentMethod.voucherMikrotik => 'Kode Voucher MikroTik',
  };
}
