// apps/shop_sphere/lib/presentations/screens/profile/shop_user_profile_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

class ShopUserProfileData {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String photoUrl;
  final String bannerUrl;
  final String role;
  final bool isActive;
  final bool isVerifiedByMatrix;
  final String verificationStatus;
  final String verifiedAt;
  final String verifiedBy;
  final String? shopId;
  final Map<String, bool> roles;
  final ShopStoreProfile? shopProfile;

  const ShopUserProfileData({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.photoUrl,
    required this.bannerUrl,
    required this.role,
    required this.isActive,
    required this.isVerifiedByMatrix,
    required this.verificationStatus,
    required this.verifiedAt,
    required this.verifiedBy,
    required this.shopId,
    required this.roles,
    required this.shopProfile,
  });

  factory ShopUserProfileData.fromRtdb({
    required String uid,
    required Map<dynamic, dynamic> userMap,
    Map<dynamic, dynamic>? shopMap,
  }) {
    String pickString(List<dynamic> sources, {String fallback = ''}) {
      for (final item in sources) {
        final value = item?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
      return fallback;
    }

    final rawRoles = userMap['roles'];
    final parsedRoles = <String, bool>{};
    if (rawRoles is Map) {
      rawRoles.forEach((key, value) {
        if (key != null) {
          parsedRoles[key.toString()] = value == true;
        }
      });
    }

    final shop = shopMap != null ? ShopStoreProfile.fromMap(shopMap) : null;
    final resolvedShopId = pickString([
      userMap['shopId'],
      userMap['shopUid'],
      shop?.shopId,
    ]);

    return ShopUserProfileData(
      uid: pickString([userMap['uid']], fallback: uid),
      name: pickString([userMap['name'], shop?.shopName], fallback: 'Pengguna'),
      email: pickString([userMap['email'], shop?.email]),
      phone: pickString([userMap['phone'], shop?.phone]),
      address: pickString([userMap['address'], shop?.address, shop?.pickupAddress]),
      photoUrl: pickString([userMap['photoUrl'], shop?.photoUrl]),
      bannerUrl: pickString([userMap['bannerUrl'], shop?.bannerUrl]),
      role: pickString([userMap['role']], fallback: 'Pengguna'),
      isActive: userMap['isActive'] != false,
      isVerifiedByMatrix: userMap['isVerifiedByMatrix'] == true,
      verificationStatus: pickString([userMap['verificationStatus']], fallback: '-'),
      verifiedAt: pickString([userMap['verifiedAt']], fallback: '-'),
      verifiedBy: pickString([userMap['verifiedBy']], fallback: '-'),
      shopId: resolvedShopId.isEmpty ? null : resolvedShopId,
      roles: parsedRoles,
      shopProfile: shop,
    );
  }
}

class ShopStoreProfile {
  final String shopId;
  final String shopName;
  final String ownerUid;
  final String sellerUid;
  final String email;
  final String phone;
  final String address;
  final String pickupAddress;
  final double? latitude;
  final double? longitude;
  final String photoUrl;
  final String bannerUrl;
  final bool isActive;
  final String updatedAt;

  const ShopStoreProfile({
    required this.shopId,
    required this.shopName,
    required this.ownerUid,
    required this.sellerUid,
    required this.email,
    required this.phone,
    required this.address,
    required this.pickupAddress,
    required this.latitude,
    required this.longitude,
    required this.photoUrl,
    required this.bannerUrl,
    required this.isActive,
    required this.updatedAt,
  });

  factory ShopStoreProfile.fromMap(Map<dynamic, dynamic> map) {
    String pickString(List<dynamic> sources, {String fallback = ''}) {
      for (final item in sources) {
        final value = item?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
      return fallback;
    }

    final coords = map['pickupCoordinates'];
    double? lat;
    double? lng;
    if (coords is Map) {
      lat = (coords['latitude'] as num?)?.toDouble();
      lng = (coords['longitude'] as num?)?.toDouble();
    }

    return ShopStoreProfile(
      shopId: pickString([map['shopId']], fallback: '-'),
      shopName: pickString([map['shopName']], fallback: 'Toko'),
      ownerUid: pickString([map['ownerUid']], fallback: '-'),
      sellerUid: pickString([map['sellerUid']], fallback: '-'),
      email: pickString([map['email']], fallback: '-'),
      phone: pickString([map['phone']], fallback: '-'),
      address: pickString([map['address']], fallback: '-'),
      pickupAddress: pickString([map['pickupAddress']], fallback: '-'),
      latitude: lat,
      longitude: lng,
      photoUrl: pickString([map['photoUrl']]),
      bannerUrl: pickString([map['bannerUrl']]),
      isActive: map['isActive'] != false,
      updatedAt: pickString([map['updatedAt']], fallback: '-'),
    );
  }
}

class ShopUserProfileScreen extends StatefulWidget {
  final String? targetUid;

  const ShopUserProfileScreen({
    super.key,
    this.targetUid,
  });

  @override
  State<ShopUserProfileScreen> createState() => _ShopUserProfileScreenState();
}

class _ShopUserProfileScreenState extends State<ShopUserProfileScreen> {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  Future<ShopUserProfileData?> _loadProfile(String uid) async {
    final userSnapshot = await _database.ref('users/$uid').get();
    if (!userSnapshot.exists || userSnapshot.value is! Map) {
      return null;
    }

    final userMap = Map<dynamic, dynamic>.from(userSnapshot.value as Map);
    final candidateShopId = (userMap['shopId'] ?? userMap['shopUid'])
            ?.toString()
            .trim() ??
        '';

    Map<dynamic, dynamic>? shopMap;
    if (candidateShopId.isNotEmpty) {
      final shopSnapshot = await _database.ref('shops/$candidateShopId').get();
      if (shopSnapshot.exists && shopSnapshot.value is Map) {
        shopMap = Map<dynamic, dynamic>.from(shopSnapshot.value as Map);
      }
    }

    return ShopUserProfileData.fromRtdb(
      uid: uid,
      userMap: userMap,
      shopMap: shopMap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final activeUid = (widget.targetUid?.trim().isNotEmpty == true)
        ? widget.targetUid!.trim()
        : (currentUser?.uid ?? '');

    if (activeUid.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil Pengguna')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_off_outlined, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Anda belum masuk ke akun Shop Sphere.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.go(AppRoutes.login),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Masuk / Login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Pengguna'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<ShopUserProfileData?>(
        future: _loadProfile(activeUid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Gagal memuat profil dari RTDB: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final profile = snapshot.data;
          if (profile == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Data profil untuk UID "$activeUid" tidak ditemukan di node users/.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return _ProfileContentView(profile: profile);
        },
      ),
    );
  }
}

class _ProfileContentView extends StatelessWidget {
  final ShopUserProfileData profile;

  const _ProfileContentView({required this.profile});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeRoleFlags = profile.roles.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              height: 160,
              width: double.infinity,
              child: profile.bannerUrl.isNotEmpty
                  ? Image.network(
                      profile.bannerUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: theme.colorScheme.primaryContainer,
                      ),
                    )
                  : Container(color: theme.colorScheme.primaryContainer),
            ),
            Positioned(
              left: 20,
              bottom: -40,
              child: CircleAvatar(
                radius: 42,
                backgroundColor: theme.colorScheme.surface,
                child: CircleAvatar(
                  radius: 38,
                  backgroundImage: profile.photoUrl.isNotEmpty
                      ? NetworkImage(profile.photoUrl)
                      : null,
                  child: profile.photoUrl.isEmpty
                      ? const Icon(Icons.person_rounded, size: 36)
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 48),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      profile.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(profile.isActive ? 'Aktif' : 'Nonaktif'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Role: ${profile.role}',
                style: theme.textTheme.bodyMedium,
              ),
              if (activeRoleFlags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: activeRoleFlags
                      .map((flag) => Chip(label: Text(flag)))
                      .toList(),
                ),
              ],
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Informasi Pribadi',
                rows: [
                  _InfoItem('UID', profile.uid),
                  _InfoItem('Email', profile.email.isEmpty ? '-' : profile.email),
                  _InfoItem(
                    'No. Telepon',
                    profile.phone.isEmpty ? '-' : profile.phone,
                  ),
                  _InfoItem(
                    'Alamat',
                    profile.address.isEmpty ? '-' : profile.address,
                  ),
                  _InfoItem(
                    'Verifikasi Matrix',
                    profile.isVerifiedByMatrix ? 'Terverifikasi' : 'Belum',
                  ),
                  _InfoItem('Status Verifikasi', profile.verificationStatus),
                  _InfoItem('Diverifikasi Oleh', profile.verifiedBy),
                  _InfoItem('Waktu Verifikasi', profile.verifiedAt),
                ],
              ),
              if (profile.shopProfile != null || profile.shopId != null) ...[
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Informasi Toko (Shop Sphere)',
                  rows: [
                    _InfoItem(
                      'Shop ID',
                      profile.shopProfile?.shopId ?? profile.shopId ?? '-',
                    ),
                    _InfoItem(
                      'Nama Toko',
                      profile.shopProfile?.shopName ?? '-',
                    ),
                    _InfoItem(
                      'Owner UID',
                      profile.shopProfile?.ownerUid ?? '-',
                    ),
                    _InfoItem(
                      'Seller UID',
                      profile.shopProfile?.sellerUid ?? '-',
                    ),
                    _InfoItem(
                      'Email Toko',
                      profile.shopProfile?.email ?? '-',
                    ),
                    _InfoItem(
                      'Telepon Toko',
                      profile.shopProfile?.phone ?? '-',
                    ),
                    _InfoItem(
                      'Alamat Toko',
                      profile.shopProfile?.address ?? '-',
                    ),
                    _InfoItem(
                      'Alamat Pickup',
                      profile.shopProfile?.pickupAddress ?? '-',
                    ),
                    _InfoItem(
                      'Koordinat Pickup',
                      (profile.shopProfile?.latitude != null &&
                              profile.shopProfile?.longitude != null)
                          ? '${profile.shopProfile!.latitude}, ${profile.shopProfile!.longitude}'
                          : '-',
                    ),
                    _InfoItem(
                      'Status Toko',
                      (profile.shopProfile?.isActive ?? true)
                          ? 'Aktif'
                          : 'Nonaktif',
                    ),
                    _InfoItem(
                      'Terakhir Diperbarui',
                      profile.shopProfile?.updatedAt ?? '-',
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoItem {
  final String label;
  final String value;

  const _InfoItem(this.label, this.value);
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<_InfoItem> rows;

  const _SectionCard({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 18),
            ...rows.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 132,
                      child: Text(
                        item.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: SelectableText(item.value),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}