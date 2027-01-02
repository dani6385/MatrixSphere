import 'package:flutter/material.dart';

enum WalletPaymentMethod {
  bankTransfer(
    key: 'bank_transfer',
    label: 'Transfer Bank',
    subtitle: 'Verifikasi manual oleh tim keuangan',
    icon: Icons.account_balance_rounded,
    adminFee: 0,
  ),
  virtualAccount(
    key: 'virtual_account',
    label: 'Virtual Account',
    subtitle: 'BCA, Mandiri, BRI, BNI',
    icon: Icons.credit_card_rounded,
    adminFee: 2500,
  ),
  qris(
    key: 'qris',
    label: 'QRIS',
    subtitle: 'Scan dari aplikasi bank / e-wallet',
    icon: Icons.qr_code_2_rounded,
    adminFee: 1000,
  ),
  eWallet(
    key: 'e_wallet',
    label: 'E-Wallet',
    subtitle: 'DANA, OVO, GoPay, ShopeePay',
    icon: Icons.account_balance_wallet_rounded,
    adminFee: 1500,
  );

  final String key;
  final String label;
  final String subtitle;
  final IconData icon;
  final int adminFee;

  const WalletPaymentMethod({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.adminFee,
  });

  static WalletPaymentMethod fromKey(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final method in values) {
      if (method.key == normalized) return method;
    }
    return WalletPaymentMethod.bankTransfer;
  }
}

@immutable
class WalletTransactionItem {
  final String id;
  final String type;
  final num amount;
  final String status;
  final String description;
  final String? methodLabel;
  final String? proofUrl;
  final String? processedByUid;
  final String? processNote;
  final int? createdAtMs;
  final bool isTopupRequest;

  const WalletTransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.status,
    required this.description,
    this.methodLabel,
    this.proofUrl,
    this.processedByUid,
    this.processNote,
    this.createdAtMs,
    this.isTopupRequest = false,
  });

  bool get isCredit {
    final t = type.toLowerCase();
    return t == 'topup' || t == 'refund' || t == 'credit' || t == 'bonus';
  }

  factory WalletTransactionItem.fromMap({
    required String id,
    required Map<dynamic, dynamic> map,
    bool isTopupRequest = false,
  }) {
    final rawAmount = map['amount'] ?? map['nominal'] ?? 0;
    final num parsedAmount = switch (rawAmount) {
      num n => n,
      String s => num.tryParse(s.trim()) ?? 0,
      _ => 0,
    };

    final rawCreatedAt = map['createdAt'] ?? map['timestamp'];
    final int? parsedCreatedAt = switch (rawCreatedAt) {
      int i => i,
      num n => n.toInt(),
      String s => int.tryParse(s.trim()) ?? DateTime.tryParse(s.trim())?.millisecondsSinceEpoch,
      _ => null,
    };

    final rawMethodLabel = map['methodLabel']?.toString().trim();
    final rawMethod = map['method']?.toString().trim();
    final resolvedMethodLabel = (rawMethodLabel != null && rawMethodLabel.isNotEmpty)
        ? rawMethodLabel
        : (rawMethod != null && rawMethod.isNotEmpty
            ? WalletPaymentMethod.fromKey(rawMethod).label
            : null);

    final rawDesc = (map['description'] ?? map['note'] ?? '').toString().trim();
    final defaultDesc = isTopupRequest
        ? 'Pengajuan Top Up${resolvedMethodLabel != null ? ' • $resolvedMethodLabel' : ''}'
        : switch ((map['type'] ?? '').toString().toLowerCase()) {
            'topup' => 'Top Up Saldo',
            'payment' => 'Pembayaran Transaksi',
            'refund' => 'Pengembalian Dana',
            'withdrawal' => 'Penarikan Saldo',
            _ => 'Mutasi Saldo',
          };

    final rawProof = (map['proofUrl'] ?? map['receiptUrl'] ?? '')
        .toString()
        .trim();
    final rawProcessedBy = (map['processedByUid'] ?? '')
        .toString()
        .trim();
    final rawProcessNote = (map['rejectReason'] ?? map['processNote'] ?? '')
        .toString()
        .trim();

    return WalletTransactionItem(
      id: id,
      type: (map['type'] ?? (isTopupRequest ? 'topup' : 'adjustment'))
          .toString()
          .trim()
          .toLowerCase(),
      amount: parsedAmount,
      status: (map['status'] ?? (isTopupRequest ? 'pending' : 'completed'))
          .toString()
          .trim()
          .toLowerCase(),
      description: rawDesc.isNotEmpty ? rawDesc : defaultDesc,
      methodLabel: resolvedMethodLabel,
      proofUrl: rawProof.isNotEmpty ? rawProof : null,
      processedByUid: rawProcessedBy.isNotEmpty ? rawProcessedBy : null,
      processNote: rawProcessNote.isNotEmpty ? rawProcessNote : null,
      createdAtMs: parsedCreatedAt,
      isTopupRequest: isTopupRequest,
    );
  }
}

@immutable
class WalletTopupPayload {
  final String uid;
  final int amount;
  final WalletPaymentMethod method;
  final String note;
  final String? proofUrl;
  final String appSourceKey;
  final int createdAtMs;

  const WalletTopupPayload({
    required this.uid,
    required this.amount,
    required this.method,
    this.note = '',
    this.proofUrl,
    required this.appSourceKey,
    required this.createdAtMs,
  });

  int get adminFee => method.adminFee;
  int get totalPay => amount + adminFee;

  Map<String, Object?> toRtdbMap() {
    final cleanNote = note.trim();
    final cleanProof = proofUrl?.trim() ?? '';
    return <String, Object?>{
      'uid': uid,
      'type': 'topup',
      'amount': amount,
      'adminFee': adminFee,
      'totalPay': totalPay,
      'currency': 'IDR',
      'method': method.key,
      'methodLabel': method.label,
      if (cleanNote.isNotEmpty) 'note': cleanNote,
      if (cleanProof.isNotEmpty) 'proofUrl': cleanProof,
      'status': 'pending',
      'appSource': appSourceKey,
      'createdAt': createdAtMs,
    };
  }
}

@immutable
class WalletData {
  static const int minTopupAmount = 10000;
  static const int maxTopupAmount = 50000000;
  static const List<int> presetAmounts = <int>[
    20000,
    50000,
    100000,
    200000,
    500000,
    1000000,
  ];

  final String uid;
  final num balance;
  final String currency;
  final int? updatedAtMs;
  final List<WalletTransactionItem> transactions;
  final List<WalletTransactionItem> topupRequests;

  const WalletData({
    this.uid = '',
    this.balance = 0,
    this.currency = 'IDR',
    this.updatedAtMs,
    this.transactions = const <WalletTransactionItem>[],
    this.topupRequests = const <WalletTransactionItem>[],
  });

  static String formatRupiah(num value, {String currency = 'IDR'}) {
    final upper = currency.trim().toUpperCase();
    final isNegative = value < 0;
    final digits = value.abs().round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    final prefix = (upper.isEmpty || upper == 'IDR') ? 'Rp ' : '$upper ';
    return '${isNegative ? '-' : ''}$prefix$buffer';
  }

  static String formatTimestamp(int? millis) {
    if (millis == null || millis <= 0) return '-';
    final dt = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  static int parseAmountDigits(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0;
    return int.tryParse(digitsOnly) ?? 0;
  }

  static String? validateTopupAmount(int amount) {
    if (amount <= 0) return 'Pilih atau masukkan nominal top up';
    if (amount < minTopupAmount) {
      return 'Minimal top up ${formatRupiah(minTopupAmount)}';
    }
    if (amount > maxTopupAmount) {
      return 'Maksimal top up ${formatRupiah(maxTopupAmount)}';
    }
    return null;
  }

  static String statusLabel(String rawStatus) {
    return switch (rawStatus.trim().toLowerCase()) {
      'pending' => 'Menunggu',
      'approved' => 'Disetujui',
      'completed' || 'success' => 'Berhasil',
      'rejected' || 'failed' => 'Ditolak',
      'cancelled' => 'Dibatalkan',
      _ => rawStatus.isEmpty ? '-' : rawStatus,
    };
  }

  static Color statusColor(String rawStatus, ColorScheme colorScheme) {
    return switch (rawStatus.trim().toLowerCase()) {
      'pending' => Colors.orange.shade700,
      'approved' || 'completed' || 'success' => Colors.green.shade700,
      'rejected' || 'failed' => colorScheme.error,
      'cancelled' => colorScheme.onSurfaceVariant,
      _ => colorScheme.primary,
    };
  }
}
