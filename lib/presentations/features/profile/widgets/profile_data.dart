import 'package:flutter/material.dart';

@immutable
class UserProfileData {
  final String name;
  final String role;
  final String email;
  final String phone;
  final String department;
  final String location;
  final String bannerUrl;
  final String avatarUrl;
  final bool isActive;

  const UserProfileData({
    required this.name,
    required this.role,
    required this.email,
    required this.phone,
    required this.department,
    required this.location,
    required this.bannerUrl,
    required this.avatarUrl,
    this.isActive = true,
  });

  factory UserProfileData.sample() {
    return const UserProfileData(
      name: 'Rina Kusuma',
      role: 'Network & System Administrator',
      email: 'rina.kusuma@perusahaan.co.id',
      phone: '+62 812-3456-7890',
      department: 'Infrastructure & Operations',
      location: 'Cianjur, Jawa Barat',
      bannerUrl:
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1200',
      avatarUrl:
          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400',
      isActive: true,
    );
  }

  UserProfileData copyWith({
    String? name,
    String? role,
    String? email,
    String? phone,
    String? department,
    String? location,
    String? bannerUrl,
    String? avatarUrl,
    bool? isActive,
  }) {
    return UserProfileData(
      name: name ?? this.name,
      role: role ?? this.role,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      department: department ?? this.department,
      location: location ?? this.location,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isActive: isActive ?? this.isActive,
    );
  }
}
