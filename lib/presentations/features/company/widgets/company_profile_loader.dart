import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class CompanyProfileData {
  final String sourcePath;
  final String name;
  final String tagline;
  final String industry;
  final String address;
  final String email;
  final String phone;
  final String website;
  final String about;
  final String vision;
  final String mission;
  final String? logoUrl;
  final String? bannerUrl;
  final double? latitude;
  final double? longitude;
  final int? radiusMeters;
  final bool active;

  const CompanyProfileData({
    this.sourcePath = 'matrix/company_profile',
    this.name = '',
    this.tagline = '',
    this.industry = 'Enterprise',
    this.address = '',
    this.email = '',
    this.phone = '',
    this.website = '',
    this.about = '',
    this.vision = '',
    this.mission = '',
    this.logoUrl,
    this.bannerUrl,
    this.latitude,
    this.longitude,
    this.radiusMeters,
    this.active = true,
  });

  CompanyProfileData copyWith({
    String? sourcePath,
    String? name,
    String? tagline,
    String? industry,
    String? address,
    String? email,
    String? phone,
    String? website,
    String? about,
    String? vision,
    String? mission,
    String? logoUrl,
    String? bannerUrl,
    double? latitude,
    double? longitude,
    int? radiusMeters,
    bool? active,
  }) {
    return CompanyProfileData(
      sourcePath: sourcePath ?? this.sourcePath,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      industry: industry ?? this.industry,
      address: address ?? this.address,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      about: about ?? this.about,
      vision: vision ?? this.vision,
      mission: mission ?? this.mission,
      logoUrl: logoUrl ?? this.logoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      active: active ?? this.active,
    );
  }
}

class CompanyProfileLoader {
  const CompanyProfileLoader._();

  static Future<String?> resolveVerifiedSellerShopId({
    String? shopId,
    String? uid,
  }) async {
    String candidateShopId = (shopId ?? matrixSessionAuth.shopId ?? '').trim();

    if (candidateShopId.isEmpty) {
      final resolvedUid =
          (uid ?? FirebaseAuth.instance.currentUser?.uid ?? '').trim();
      if (resolvedUid.isEmpty) return null;

      try {
        final accessMap = await rtdbService.getMap('uid_access/$resolvedUid');
        candidateShopId = (accessMap?['primaryShopId'] ?? '').toString().trim();
      } catch (_) {}

      if (candidateShopId.isEmpty) {
        try {
          final userMap = await rtdbService.getMap('users/$resolvedUid');
          candidateShopId = (userMap?['primaryShopId'] ?? '').toString().trim();
        } catch (_) {}
      }
    }

    if (candidateShopId.isEmpty) return null;

    try {
      final shopMap = await rtdbService.getMap('shopId/$candidateShopId');
      if (shopMap == null || shopMap.isEmpty) return null;

      final status = (shopMap['status'] ?? '').toString().trim().toLowerCase();
      final isVerified =
          shopMap['verified'] == true &&
          shopMap['active'] != false &&
          (status.isEmpty || status == 'active' || status == 'approved');

      return isVerified ? candidateShopId : null;
    } catch (_) {
      return null;
    }
  }

  static List<String> buildCandidatePaths({
    String? shopId,
    bool isMatrixWorker = false,
    String? customPath,
    bool isVerifiedSeller = true,
  }) {
    final paths = <String>[];
    final cleanCustom = (customPath ?? '').trim();
    final cleanShopId = (shopId ?? matrixSessionAuth.shopId ?? '').trim();

    if (cleanCustom.isNotEmpty) paths.add(cleanCustom);

    if (cleanShopId.isNotEmpty && !isMatrixWorker && isVerifiedSeller) {
      paths.add('shopId/$cleanShopId/company_profile');
      paths.add('matrix/company_profile');
    } else {
      paths.add('matrix/company_profile');
      if (cleanShopId.isNotEmpty && isVerifiedSeller) {
        paths.add('shopId/$cleanShopId/company_profile');
      }
    }

    // Fallback ke node yang sudah ada di RTDB export
    paths.add('attendance_config/matrix');
    paths.add('company_profile');
    return paths.toSet().toList();
  }

  static Future<CompanyProfileData?> load({
    String? shopId,
    bool isMatrixWorker = false,
    String? customPath,
    bool? isVerifiedSeller,
  }) async {
    final cleanCustom = (customPath ?? '').trim();
    final String? verifiedShopId;
    final bool resolvedVerified;
    if (isVerifiedSeller != null) {
      resolvedVerified = isVerifiedSeller;
      verifiedShopId = isVerifiedSeller ? shopId : null;
    } else if (!isMatrixWorker && cleanCustom.isEmpty) {
      verifiedShopId = await resolveVerifiedSellerShopId(shopId: shopId);
      resolvedVerified = verifiedShopId != null;
    } else {
      verifiedShopId = shopId;
      resolvedVerified = false;
    }

    final paths = buildCandidatePaths(
      shopId: verifiedShopId ?? shopId,
      isMatrixWorker: isMatrixWorker,
      customPath: customPath,
      isVerifiedSeller: resolvedVerified,
    );

    for (final path in paths) {
      try {
        final raw = await rtdbService.getMap(path);
        if (raw == null || raw.isEmpty) continue;

        final name =
            (raw['name'] ?? raw['companyName'] ?? raw['displayName'] ?? '')
                .toString()
                .trim();
        if (name.isEmpty) continue;

        double? toDouble(Object? v) =>
            v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
        int? toInt(Object? v) =>
            v is int ? v : int.tryParse(v?.toString() ?? '');

        return CompanyProfileData(
          sourcePath: path,
          name: name,
          tagline: (raw['tagline'] ?? raw['subtitle'] ?? '').toString().trim(),
          address: (raw['address'] ?? '').toString().trim(),
          email: (raw['email'] ?? '').toString().trim(),
          phone: (raw['phone'] ?? raw['phoneNumber'] ?? '').toString().trim(),
          about: (raw['about'] ?? raw['description'] ?? '').toString().trim(),
          vision: (raw['vision'] ?? raw['visi'] ?? '').toString().trim(),
          mission: (raw['mission'] ?? raw['misi'] ?? '').toString().trim(),
          logoUrl: (raw['logoPhotoUrl'] ?? raw['logoUrl'] ?? raw['photoUrl'])
              ?.toString()
              .trim(),
          bannerUrl: (raw['bannerUrl'] ?? raw['coverUrl'])?.toString().trim(),
          latitude: toDouble(raw['latitude']),
          longitude: toDouble(raw['longitude']),
          radiusMeters: toInt(raw['radiusMeters']),
          active: raw['active'] != false,
        );
      } catch (_) {
        // Lewati path yang permission-denied atau kosong agar fallback tetap jalan.
      }
    }

    return null;
  }
}
