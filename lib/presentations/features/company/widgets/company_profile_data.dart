import 'package:flutter/material.dart';

@immutable
class CompanyProfileData {
  final String name;
  final String tagline;
  final String description;
  final String foundedYear;
  final String industry;
  final String email;
  final String phone;
  final String website;
  final String address;
  final String bannerUrl;
  final String logoUrl;
  final bool isVerified;

  const CompanyProfileData({
    required this.name,
    required this.tagline,
    required this.description,
    required this.foundedYear,
    required this.industry,
    required this.email,
    required this.phone,
    required this.website,
    required this.address,
    required this.bannerUrl,
    required this.logoUrl,
    this.isVerified = true,
  });

  factory CompanyProfileData.sample() {
    return const CompanyProfileData(
      name: 'PT Rumahonline Nusantara',
      tagline: 'Infrastruktur Jaringan, Otomasi & Solusi Digital',
      description:
          'Penyedia layanan manajemen jaringan terkelola, telemetri industri, '
          'dan sistem administrasi terintegrasi untuk operasional yang andal.',
      foundedYear: '2021',
      industry: 'Network & IT Infrastructure',
      email: 'info@rumahonline.co.id',
      phone: '+62 263-000-0000',
      website: 'https://rumahonline.co.id',
      address: 'Cinangsi, Kab. Cianjur, Jawa Barat',
      bannerUrl:
          'https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?w=1200',
      logoUrl:
          'https://images.unsplash.com/photo-1560179707-f14e90ef3623?w=400',
      isVerified: true,
    );
  }

  CompanyProfileData copyWith({
    String? name,
    String? tagline,
    String? description,
    String? foundedYear,
    String? industry,
    String? email,
    String? phone,
    String? website,
    String? address,
    String? bannerUrl,
    String? logoUrl,
    bool? isVerified,
  }) {
    return CompanyProfileData(
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      description: description ?? this.description,
      foundedYear: foundedYear ?? this.foundedYear,
      industry: industry ?? this.industry,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      address: address ?? this.address,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
