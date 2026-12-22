import 'package:flutter/material.dart';

enum TransactionType { income, expense }

enum TransactionStatus { completed, pending, failed }

@immutable
class TransactionItem {
  final String id;
  final String title;
  final String referenceCode;
  final String category;
  final String channel; // misal: orders/SHOP-01, matrix_cashflow, Transfer Bank
  final double amount;
  final TransactionType type;
  final TransactionStatus status;
  final DateTime timestamp;
  final String? counterparty;
  final String? note;

  const TransactionItem({
    required this.id,
    required this.title,
    required this.referenceCode,
    required this.category,
    required this.channel,
    required this.amount,
    required this.type,
    required this.status,
    required this.timestamp,
    this.counterparty,
    this.note,
  });

  TransactionItem copyWith({
    String? id,
    String? title,
    String? referenceCode,
    String? category,
    String? channel,
    double? amount,
    TransactionType? type,
    TransactionStatus? status,
    DateTime? timestamp,
    String? counterparty,
    String? note,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      referenceCode: referenceCode ?? this.referenceCode,
      category: category ?? this.category,
      channel: channel ?? this.channel,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
      counterparty: counterparty ?? this.counterparty,
      note: note ?? this.note,
    );
  }
}

@immutable
class TransactionCompanyDrawer {
  final String name;
  final String subtitle;
  final String bannerUrl;
  final String photoUrl;

  const TransactionCompanyDrawer({
    required this.name,
    required this.subtitle,
    required this.bannerUrl,
    required this.photoUrl,
  });
}

@immutable
class TransactionUserDrawer {
  final String name;
  final String roleLabel;
  final String email;
  final String bannerUrl;
  final String photoUrl;
  final bool isOnline;

  const TransactionUserDrawer({
    required this.name,
    required this.roleLabel,
    required this.email,
    required this.bannerUrl,
    required this.photoUrl,
    this.isOnline = true,
  });
}
