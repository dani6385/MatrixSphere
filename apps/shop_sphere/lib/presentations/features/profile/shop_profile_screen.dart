import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ShopProfileScreen extends StatefulWidget {
  final String userId;

  const ShopProfileScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ShopProfileScreen> createState() => _ShopProfileScreenState();
}

class _ShopProfileScreenState extends State<ShopProfileScreen> {
  static const String _appKey = 'shop_sphere';
  static const String _appTitle = 'Shop Sphere';
  static const String _packageName = 'com.Shop.sphere';

  final _profileFormKey = GlobalKey<FormState>();
  final _shopFormKey = GlobalKey<FormState>();

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _pickupAddressController = TextEditingController();
  final TextEditingController _latController =
      TextEditingController(text: '-6.820000');
  final TextEditingController _lngController =
      TextEditingController(text: '107.140000');

  late final String _effectiveUid;
  late final DatabaseReference _userRef;
  late final DatabaseReference _pendingShopRef;

  bool _isLoading = true;
  bool _isSavingProfile = false;
  bool _isSubmittingShop = false;
  bool _initializedControllers = false;

  Map<String, dynamic> _userData = {};
  Map<String, dynamic>? _pendingShopData;

  @override
  void initState() {
    super.initState();
    final authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _effectiveUid = widget.userId.isNotEmpty ? widget.userId : authUid;

    crashlyticsService.setCustomKey('app_name', _appKey);
    crashlyticsService.setCustomKey('screen', 'ShopProfileScreen');

    _userRef = FirebaseDatabase.instance.ref('users/$_effectiveUid');
    _pendingShopRef =
        FirebaseDatabase.instance.ref('shops_pending_approval/$_effectiveUid');

    _loadInitialData();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _shopNameController.dispose();
    _pickupAddressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    if (_effectiveUid.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _userRef.get(),
        _pendingShopRef.get(),
      ]);

      final userSnap = results[0];
      final pendingSnap = results[1];

      final rawUser = userSnap.value;
      final parsedUser = rawUser is Map
          ? rawUser.map((k, v) => MapEntry(k.toString(), v))
          : <String, dynamic>{};

      final rawPending = pendingSnap.value;
      final parsedPending = rawPending is Map
          ? rawPending.map((k, v) => MapEntry(k.toString(), v))
          : null;

      if (!_initializedControllers) {
        final currentUser = FirebaseAuth.instance.currentUser;
        _fullNameController.text = (parsedUser['displayName'] ??
                parsedUser['fullName'] ??
                currentUser?.displayName ??
                '')
            .toString();
        _phoneController.text = (parsedUser['phone'] ?? '').toString();
        _addressController.text = (parsedUser['address'] ?? '').toString();

        if (parsedPending != null) {
          _shopNameController.text =
              (parsedPending['shopName'] ?? '').toString();
          _pickupAddressController.text =
              (parsedPending['pickupAddress'] ?? '').toString();
          final coords = parsedPending['pickupCoordinates'];
          if (coords is Map) {
            if (coords['latitude'] != null) {
              _latController.text = coords['latitude'].toString();
            }
            if (coords['longitude'] != null) {
              _lngController.text = coords['longitude'].toString();
            }
          }
        } else if (_addressController.text.isNotEmpty) {
          _pickupAddressController.text = _addressController.text;
        }
        _initializedControllers = true;
      }

      if (!mounted) return;
      setState(() {
        _userData = parsedUser;
        _pendingShopData = parsedPending;
        _isLoading = false;
      });
    } catch (e, stack) {
      await _logError(
        error: e,
        stack: stack,
        reason: 'rtdb_load_shop_profile_failed',
        info: ['uid: $_effectiveUid'],
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Gagal memuat profil: $e');
    }
  }

  bool get _isProfileComplete {
    final name = (_userData['displayName'] ?? _userData['fullName'] ?? '')
        .toString()
        .trim();
    final phone = (_userData['phone'] ?? '').toString().trim();
    final address = (_userData['address'] ?? '').toString().trim();
    return _effectiveUid.isNotEmpty &&
        name.isNotEmpty &&
        phone.isNotEmpty &&
        address.isNotEmpty;
  }

  bool get _isVerifiedByMatrix => _userData['isVerifiedByMatrix'] == true;

  bool get _isSeller {
    final roles = _userData['roles'];
    final nestedSeller = roles is Map && roles['isSeller'] == true;
    return _userData['isSeller'] == true || nestedSeller;
  }

  String get _verificationStatus =>
      (_userData['verificationStatus'] ?? 'unverified').toString();

  Future<void> _saveProfile() async {
    if (_effectiveUid.isEmpty) {
      _showSnack('Sesi akun tidak ditemukan. Silakan login ulang.');
      return;
    }
    if (!(_profileFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isSavingProfile = true);
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final email = (currentUser?.email ?? _userData['email'] ?? '').toString();
      final displayName = _fullNameController.text.trim();
      final phone = _phoneController.text.trim();
      final address = _addressController.text.trim();

      // Hanya menulis field profil yang diizinkan oleh rule_rtdb.json
      // (tidak menyentuh field terkunci seperti isMatrixMember, isSeller, isShopMember, isVerifiedByMatrix, verificationStatus)
      final payload = <String, Object?>{
        'uid': _effectiveUid,
        'email': email,
        'displayName': displayName,
        'fullName': displayName,
        'phone': phone,
        'address': address,
        'updatedAt': ServerValue.timestamp,
      };

      if (_userData['createdAt'] == null) {
        payload['createdAt'] = ServerValue.timestamp;
      }

      await _userRef.update(payload);

      if (currentUser != null && currentUser.displayName != displayName) {
        await currentUser.updateDisplayName(displayName);
      }

      if (_pickupAddressController.text.trim().isEmpty) {
        _pickupAddressController.text = address;
      }

      await _loadInitialData();
      _showSnack('Profil pengguna berhasil disimpan.');
    } catch (e, stack) {
      await _logError(
        error: e,
        stack: stack,
        reason: e.toString().toLowerCase().contains('permission-denied')
            ? 'rtdb_permission_denied_save_profile'
            : 'rtdb_save_profile_failed',
        info: ['path: users/$_effectiveUid', 'uid: $_effectiveUid'],
      );
      _showSnack('Gagal menyimpan profil: $e');
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _submitShopApplication() async {
    if (!_isProfileComplete) {
      _showSnack('Lengkapi dan simpan profil terlebih dahulu sebelum mendaftar toko.');
      return;
    }
    if (!(_shopFormKey.currentState?.validate() ?? false)) return;

    final lat = double.tryParse(_latController.text.trim());
    final lng = double.tryParse(_lngController.text.trim());
    if (lat == null || lng == null) {
      _showSnack('Koordinat latitude dan longitude harus berupa angka.');
      return;
    }

    setState(() => _isSubmittingShop = true);
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final email = (currentUser?.email ?? _userData['email'] ?? '').toString();
      if (email.isEmpty) {
        throw Exception('Email akun tidak tersedia untuk pendaftaran toko.');
      }

      // Sesuai validasi node `shops_pending_approval/$uid` di rule_rtdb.json
      await _pendingShopRef.set({
        'ownerUid': _effectiveUid,
        'shopName': _shopNameController.text.trim(),
        'email': email,
        'ownerName': _fullNameController.text.trim(),
        'ownerPhone': _phoneController.text.trim(),
        'pickupAddress': _pickupAddressController.text.trim(),
        'pickupCoordinates': {
          'latitude': lat,
          'longitude': lng,
        },
        'createdAt': ServerValue.timestamp,
        'status': 'pending',
      });

      await _loadInitialData();
      _showSnack('Pengajuan toko dikirim dan menunggu persetujuan Matrix.');
    } catch (e, stack) {
      await _logError(
        error: e,
        stack: stack,
        reason: e.toString().toLowerCase().contains('permission-denied')
            ? 'rtdb_permission_denied_submit_shop'
            : 'rtdb_submit_shop_failed',
        info: [
          'path: shops_pending_approval/$_effectiveUid',
          'uid: $_effectiveUid',
        ],
      );
      _showSnack('Gagal mengajukan toko: $e');
    } finally {
      if (mounted) setState(() => _isSubmittingShop = false);
    }
  }

  Future<void> _logError({
    required Object error,
    required StackTrace stack,
    required String reason,
    List<String> info = const [],
  }) async {
    await reportAppError(
      crashlytics: crashlyticsService,
      rtdb: crashReportRtdbService,
      appKey: _appKey,
      appTitle: _appTitle,
      packageName: _packageName,
      error: error,
      stackTrace: stack,
      reason: reason,
      information: [
        'screen: ShopProfileScreen',
        ...info,
      ],
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final email = (FirebaseAuth.instance.currentUser?.email ??
            _userData['email'] ??
            '-')
        .toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Kesiapan Toko'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _isLoading ? null : _loadInitialData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _effectiveUid.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'User ID belum tersedia. Silakan masuk terlebih dahulu.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadInitialData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildAccountStatusCard(email),
                      const SizedBox(height: 16),
                      _buildProfileFormCard(),
                      const SizedBox(height: 16),
                      _buildShopRegistrationCard(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildAccountStatusCard(String email) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Identitas Akun Ekosistem',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('UID: $_effectiveUid'),
            Text('Email: $email'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: Icon(
                    _isProfileComplete ? Icons.check_circle : Icons.info_outline,
                    size: 18,
                  ),
                  label: Text(
                    _isProfileComplete ? 'Profil Lengkap' : 'Profil Belum Lengkap',
                  ),
                ),
                Chip(
                  avatar: Icon(
                    _isVerifiedByMatrix ? Icons.verified : Icons.hourglass_bottom,
                    size: 18,
                  ),
                  label: Text('Verifikasi Matrix: $_verificationStatus'),
                ),
                Chip(
                  avatar: Icon(
                    _isSeller ? Icons.store : Icons.store_mall_directory_outlined,
                    size: 18,
                  ),
                  label: Text(
                    _isSeller ? 'Akses Seller Aktif' : 'Belum Aktif sebagai Seller',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileFormCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _profileFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. Lengkapi Data Profil Utama',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Data ini menjadi dasar identitas sebelum membuka toko dan menggunakan Seller Sphere.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Nama lengkap wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP / WhatsApp',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (val) => (val == null || val.trim().length < 9)
                    ? 'Nomor HP aktif wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alamat Lengkap Domisili',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.home_outlined),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Alamat lengkap wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSavingProfile ? null : _saveProfile,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    _isSavingProfile ? 'Menyimpan...' : 'Simpan Profil',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopRegistrationCard() {
    final pendingStatus = _pendingShopData?['status']?.toString();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _shopFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '2. Pengajuan Toko / Seller Sphere',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                _isProfileComplete
                    ? 'Profil siap. Ajukan pembuatan toko agar akun dapat diverifikasi untuk Seller Sphere.'
                    : 'Lengkapi dan simpan profil pada langkah 1 untuk membuka formulir pengajuan toko.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (pendingStatus != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Status Pengajuan Toko: ${pendingStatus.toUpperCase()} '
                    '(${_pendingShopData?['shopName'] ?? '-'})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _shopNameController,
                enabled: _isProfileComplete,
                decoration: const InputDecoration(
                  labelText: 'Nama Toko',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Nama toko wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pickupAddressController,
                enabled: _isProfileComplete,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alamat Pickup / Operasional Toko',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Alamat pickup wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latController,
                      enabled: _isProfileComplete,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _lngController,
                      enabled: _isProfileComplete,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (!_isProfileComplete || _isSubmittingShop)
                      ? null
                      : _submitShopApplication,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(
                    _isSubmittingShop
                        ? 'Mengirim Pengajuan...'
                        : 'Ajukan Pembuatan Toko',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}