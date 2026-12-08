// matrixsphere/apps/shop_sphere/lib/presentations/screens/home/shop_home_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

class ShopHomeScreen extends StatefulWidget {
  final String userId;

  const ShopHomeScreen({super.key, required this.userId});

  @override
  State<ShopHomeScreen> createState() => _ShopHomeScreenState();
}

class _ShopHomeScreenState extends State<ShopHomeScreen> {
  static const String _appKey = 'shop_sphere';
  static const String _appTitle = 'Shop Sphere';
  static const String _packageName = 'com.Shop.sphere';

  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  bool _isSyncingProfile = false;
  String? _profileStatusMessage;

  String get _effectiveUserId {
    if (widget.userId.trim().isNotEmpty) return widget.userId.trim();
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  @override
  void initState() {
    super.initState();
    crashlyticsService.setCustomKey('app_name', _appKey);
    crashlyticsService.setCustomKey('screen', 'ShopHomeScreen');
    _ensureUserProfileInitialized();
  }

  Future<void> _ensureUserProfileInitialized() async {
    final user = FirebaseAuth.instance.currentUser;
    final uid = _effectiveUserId;
    if (user == null || uid.isEmpty) return;

    setState(() => _isSyncingProfile = true);
    try {
      final userRef = _db.child('users/$uid');
      final snapshot = await userRef.get();

      if (!snapshot.exists) {
        await userRef.set({
          'uid': uid,
          'email': user.email ?? '',
          'displayName': user.displayName ?? '',
          'phone': user.phoneNumber ?? '',
          'address': '',
          'isShopMember': true,
          'isSeller': false,
          'isMatrixMember': false,
          'isVerifiedByMatrix': false,
          'verificationStatus': 'unverified',
          'roles': {
            'isShopMember': true,
            'isSeller': false,
            'isMatrixMember': false,
            'isAdmin': false,
          },
          'createdAt': ServerValue.timestamp,
          'updatedAt': ServerValue.timestamp,
        });
      } else {
        await userRef.update({
          'uid': uid,
          if ((user.email ?? '').isNotEmpty) 'email': user.email,
          'updatedAt': ServerValue.timestamp,
        });
      }

      if (!mounted) return;
      setState(() {
        _profileStatusMessage = 'Profil akun tersinkronisasi ($uid)';
      });
    } catch (e, stack) {
      await reportAppError(
        crashlytics: crashlyticsService,
        rtdb: crashReportRtdbService,
        appKey: _appKey,
        appTitle: _appTitle,
        packageName: _packageName,
        error: e,
        stackTrace: stack,
        reason: 'shop_home_init_profile_failed',
        information: ['screen: ShopHomeScreen', 'userId: $uid'],
      );
      if (!mounted) return;
      setState(() {
        _profileStatusMessage = 'Gagal sinkronisasi profil: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isSyncingProfile = false);
      }
    }
  }

  void _openProfileTab() {
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell != null) {
      shell.goBranch(4);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Buka tab Profil untuk melengkapi data.')),
      );
  }

  void _openCartTab() {
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell != null) {
      shell.goBranch(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _effectiveUserId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop Sphere'),
        actions: [
          IconButton(
            onPressed: _openCartTab,
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'Keranjang',
          ),
        ],
      ),
      body: uid.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_off_outlined, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'Sesi pengguna belum aktif (userId kosong).',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Masuk terlebih dahulu untuk membuat dan melengkapi profil sebelum membuka toko.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _openProfileTab,
                      child: const Text('Buka Halaman Profil'),
                    ),
                  ],
                ),
              ),
            )
          : StreamBuilder<DatabaseEvent>(
              stream: _db.child('users/$uid').onValue,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Gagal memuat profil pengguna: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final raw = snapshot.data?.snapshot.value;
                final map = raw is Map
                    ? raw.map((k, v) => MapEntry(k.toString(), v))
                    : <String, dynamic>{};

                final displayName = (map['displayName'] ?? '')
                    .toString()
                    .trim();
                final phone = (map['phone'] ?? '').toString().trim();
                final address = (map['address'] ?? '').toString().trim();
                final verificationStatus =
                    (map['verificationStatus'] ?? 'unverified').toString();
                final isProfileComplete =
                    displayName.isNotEmpty &&
                    phone.isNotEmpty &&
                    address.isNotEmpty;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    displayName.isEmpty
                                        ? 'Lengkapi Profil Akun'
                                        : 'Halo, $displayName',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (_isSyncingProfile)
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'User ID: $uid',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isProfileComplete
                                  ? 'Profil lengkap • Status verifikasi: $verificationStatus'
                                  : 'Profil belum lengkap (nama, nomor HP, atau alamat masih kosong).',
                            ),
                            if (_profileStatusMessage != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _profileStatusMessage!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: _openProfileTab,
                                  icon: const Icon(Icons.edit_outlined),
                                  label: Text(
                                    isProfileComplete
                                        ? 'Kelola Profil & Toko'
                                        : 'Lengkapi Profil',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _ensureUserProfileInitialized,
                                  child: const Text('Sinkronkan'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Kesiapan Buka Toko / Seller Sphere',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: Icon(
                          isProfileComplete
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                        ),
                        title: const Text('Data Identitas & Alamat'),
                        subtitle: Text(
                          isProfileComplete
                              ? 'Siap dipakai untuk pengajuan toko & profil seller.'
                              : 'Isi nama lengkap, nomor HP, dan alamat di tab Profil.',
                        ),
                        trailing: TextButton(
                          onPressed: _openProfileTab,
                          child: const Text('Isi Data'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Katalog Produk',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    StreamBuilder<DatabaseEvent>(
                      stream: _db.child('products').limitToLast(20).onValue,
                      builder: (context, prodSnap) {
                        if (prodSnap.hasError) {
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                'Gagal memuat katalog: ${prodSnap.error}',
                              ),
                            ),
                          );
                        }

                        final prodRaw = prodSnap.data?.snapshot.value;
                        final items = <Map<String, dynamic>>[];
                        if (prodRaw is Map) {
                          prodRaw.forEach((key, value) {
                            if (value is Map) {
                              items.add({
                                'id': key.toString(),
                                'name': (value['name'] ?? 'Produk').toString(),
                                'price': (value['price'] as num?)?.toInt() ?? 0,
                                'stock': (value['stock'] as num?)?.toInt() ?? 0,
                              });
                            }
                          });
                        }

                        if (prodSnap.connectionState ==
                                ConnectionState.waiting &&
                            items.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        if (items.isEmpty) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Belum ada produk di katalog.'),
                            ),
                          );
                        }

                        return Column(
                          children: items.map((item) {
                            return Card(
                              child: ListTile(
                                title: Text(item['name'].toString()),
                                subtitle: Text('Stok: ${item['stock']}'),
                                trailing: Text('Rp ${item['price']}'),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    const AppVersionText(
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
