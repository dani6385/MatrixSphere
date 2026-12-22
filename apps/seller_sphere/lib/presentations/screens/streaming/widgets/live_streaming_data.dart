import 'package:flutter/material.dart';

enum SellerStreamProtocol { rtsp, rtmp, srt, webrtc }

enum LiveBroadcastState { idle, connecting, live }

@immutable
class SellerStreamChannel {
  final String id;
  final String title;
  final String category;
  final String ingestUrl; // misal: rtmp://live.matrixsphere.local/seller/room1
  final SellerStreamProtocol protocol;
  final bool isOnline;
  final int viewerCount;
  final String? thumbnailUrl;
  final String? resolutionLabel;
  final String? bitrateLabel;

  const SellerStreamChannel({
    required this.id,
    required this.title,
    required this.category,
    required this.ingestUrl,
    this.protocol = SellerStreamProtocol.rtmp,
    this.isOnline = false,
    this.viewerCount = 0,
    this.thumbnailUrl,
    this.resolutionLabel = '1080p',
    this.bitrateLabel = '3.5 Mbps',
  });

  SellerStreamChannel copyWith({
    String? id,
    String? title,
    String? category,
    String? ingestUrl,
    SellerStreamProtocol? protocol,
    bool? isOnline,
    int? viewerCount,
    String? thumbnailUrl,
    String? resolutionLabel,
    String? bitrateLabel,
  }) {
    return SellerStreamChannel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      ingestUrl: ingestUrl ?? this.ingestUrl,
      protocol: protocol ?? this.protocol,
      isOnline: isOnline ?? this.isOnline,
      viewerCount: viewerCount ?? this.viewerCount,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      resolutionLabel: resolutionLabel ?? this.resolutionLabel,
      bitrateLabel: bitrateLabel ?? this.bitrateLabel,
    );
  }
}

@immutable
class SellerChatMessage {
  final String id;
  final String sender;
  final String message;
  final String timeLabel;
  final bool isSeller;

  const SellerChatMessage({
    required this.id,
    required this.sender,
    required this.message,
    required this.timeLabel,
    this.isSeller = false,
  });
}

@immutable
class CompanyDrawerProfile {
  final String name;
  final String tagline;
  final String bannerUrl;
  final String logoUrl;

  const CompanyDrawerProfile({
    required this.name,
    required this.tagline,
    required this.bannerUrl,
    required this.logoUrl,
  });
}

@immutable
class SellerDrawerProfile {
  final String name;
  final String shopName;
  final String email;
  final String bannerUrl;
  final String avatarUrl;
  final bool isLive;
  final int totalFollowers;
  final int totalSalesCount;

  const SellerDrawerProfile({
    required this.name,
    required this.shopName,
    required this.email,
    required this.bannerUrl,
    required this.avatarUrl,
    this.isLive = false,
    this.totalFollowers = 0,
    this.totalSalesCount = 0,
  });
}
