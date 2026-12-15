class CompanyProfileModel {
  final String name;
  final String tagline;
  final String email;
  final String phone;
  final String address;
  final String website;
  final String description;
  final String? bannerUrl;
  final String? logoUrl;

  const CompanyProfileModel({
    this.name = '',
    this.tagline = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.website = '',
    this.description = '',
    this.bannerUrl,
    this.logoUrl,
  });

  bool get hasBanner => bannerUrl != null && bannerUrl!.trim().isNotEmpty;
  bool get hasLogo => logoUrl != null && logoUrl!.trim().isNotEmpty;

  factory CompanyProfileModel.fromMap(Map<String, dynamic> map) {
    return CompanyProfileModel(
      name: (map['name'] ?? '').toString(),
      tagline: (map['tagline'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      website: (map['website'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      bannerUrl: (map['banner_url'] ?? map['bannerUrl'])?.toString(),
      logoUrl: (map['logo_url'] ?? map['logoUrl'])?.toString(),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'name': name,
      'tagline': tagline,
      'email': email,
      'phone': phone,
      'address': address,
      'website': website,
      'description': description,
      'banner_url': bannerUrl ?? '',
      'logo_url': logoUrl ?? '',
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  CompanyProfileModel copyWith({
    String? name,
    String? tagline,
    String? email,
    String? phone,
    String? address,
    String? website,
    String? description,
    String? bannerUrl,
    String? logoUrl,
  }) {
    return CompanyProfileModel(
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      website: website ?? this.website,
      description: description ?? this.description,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      logoUrl: logoUrl ?? this.logoUrl,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CompanyProfileModel &&
        other.name == name &&
        other.tagline == tagline &&
        other.email == email &&
        other.phone == phone &&
        other.address == address &&
        other.website == website &&
        other.description == description &&
        other.bannerUrl == bannerUrl &&
        other.logoUrl == logoUrl;
  }

  @override
  int get hashCode => Object.hash(
        name,
        tagline,
        email,
        phone,
        address,
        website,
        description,
        bannerUrl,
        logoUrl,
      );
}