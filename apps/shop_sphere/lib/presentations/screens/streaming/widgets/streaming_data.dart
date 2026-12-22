import 'package:flutter/material.dart';

enum StreamProtocol { rtsp, hls, webrtc, onvif }

@immutable
class StreamChannelItem {
  final String id;
  final String name;
  final String location;
  final String sourceLabel; // misal: MediaMTX / DVR-01 / DH-IPC-HFW
  final String streamUrl;
  final StreamProtocol protocol;
  final bool isOnline;
  final String? thumbnailUrl;
  final String? latencyLabel;
  final String? resolutionLabel;

  const StreamChannelItem({
    required this.id,
    required this.name,
    required this.location,
    required this.sourceLabel,
    required this.streamUrl,
    this.protocol = StreamProtocol.rtsp,
    this.isOnline = true,
    this.thumbnailUrl,
    this.latencyLabel,
    this.resolutionLabel,
  });

  StreamChannelItem copyWith({
    String? id,
    String? name,
    String? location,
    String? sourceLabel,
    String? streamUrl,
    StreamProtocol? protocol,
    bool? isOnline,
    String? thumbnailUrl,
    String? latencyLabel,
    String? resolutionLabel,
  }) {
    return StreamChannelItem(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      streamUrl: streamUrl ?? this.streamUrl,
      protocol: protocol ?? this.protocol,
      isOnline: isOnline ?? this.isOnline,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      latencyLabel: latencyLabel ?? this.latencyLabel,
      resolutionLabel: resolutionLabel ?? this.resolutionLabel,
    );
  }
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
class UserDrawerProfile {
  final String name;
  final String roleLabel;
  final String email;
  final String bannerUrl;
  final String avatarUrl;
  final bool isOnline;

  const UserDrawerProfile({
    required this.name,
    required this.roleLabel,
    required this.email,
    required this.bannerUrl,
    required this.avatarUrl,
    this.isOnline = true,
  });
}
