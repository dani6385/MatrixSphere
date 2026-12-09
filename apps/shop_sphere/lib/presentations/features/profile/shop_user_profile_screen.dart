// apps/shop_sphere/lib/presentations/screens/profile/shop_user_profile_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final Map<String, bool> roles;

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
    required this.roles,
  });

  factory ShopUserProfileData.fromMap({
    required String uid,
    required Map<dynamic, dynamic> userMap,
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

    return ShopUserProfileData(
      uid: pickString([userMap['uid']], fallback: uid),
      name: pickString([userMap['name']], fallback: 'Pengguna'),
      email: pickString([userMap['email']]),
      phone: pickString([userMap['phone']]),
      address: pickString([userMap['address']]),
      photoUrl: pickString([userMap['photoUrl']]),
      bannerUrl: pickString([userMap['bannerUrl']]),
      role: pickString([userMap['role']], fallback: 'Anggota'),
      isActive: userMap['isActive'] != false,
      isVerifiedByMatrix: userMap['isVerifiedByMatrix'] == true,
      verificationStatus:
          pickString([userMap['verificationStatus']], fallback: '-'),
      verifiedAt: pickString([userMap['verifiedAt']], fallback: '-'),
      verifiedBy: pickString([userMap['verifiedBy']], fallback: '-'),
      roles: parsedRoles,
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

  ShopUserProfileData? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  String get _activeUid {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (widget.targetUid != null && widget.targetUid!.trim().isNotEmpty) {
      return widget.targetUid!.trim();
    }
    return currentUser?.uid.trim() ?? '';
  }

  @override
  void initState() {
    super.initState();
    _fetchProfile(showLoading: true);
  }

  Future<void> _fetchProfile({bool showLoading = false}) async {
    final uid = _activeUid;
    if (uid.isEmpty) {
      if (!mounted) return;
      setState(() {
        _profile = null;
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final snapshot = await _database.ref('users/$uid').get();
      if (!mounted) return;

      if (!snapshot.exists || snapshot.value is! Map) {
        setState(() {
          _profile = null;
          _isLoading = false;
          _errorMessage =
              'Data profil untuk UID "$uid" tidak ditemukan di node users/.';
        });
        return;
      }

      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      setState(() {
        _profile = ShopUserProfileData.fromMap(uid: uid, userMap: map);
        _isLoading = false;
        _errorMessage = null;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final isPermDenied = e.code == 'permission-denied' ||
          (e.message?.toLowerCase().contains('permission denied') ?? false);
      setState(() {
        _isLoading = false;
        _errorMessage = isPermDenied
            ? 'Akses profil ditolak oleh aturan RTDB untuk UID "$uid".'
            : 'Gagal memuat profil dari RTDB: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil dari RTDB: $e';
      });
    }
  }

  Future<void> _openEditProfileSheet(ShopUserProfileData profile) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _EditShopUserProfileSheet(
        database: _database,
        profile: profile,
      ),
    );

    if (updated == true && mounted) {
      await _fetchProfile(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    }
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _activeUid;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: uid.isEmpty
            ? _UnauthenticatedView(
                onBack: () => _handleBack(context),
                onLogin: () => context.go(AppRoutes.login),
              )
            : RefreshIndicator(
                onRefresh: () => _fetchProfile(showLoading: false),
                child: _buildBody(context, uid, _profile),
              ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    String uid,
    ShopUserProfileData? profile,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;

    if (_isLoading && profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && profile == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, topPadding + 24, 24, 32),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => _handleBack(context),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          const SizedBox(height: 60),
          const Icon(Icons.lock_outline_rounded, size: 46),
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: () => _fetchProfile(showLoading: true),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Muat Ulang'),
            ),
          ),
        ],
      );
    }

    if (profile == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, topPadding + 24, 24, 32),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => _handleBack(context),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          const SizedBox(height: 60),
          Text(
            'Data profil untuk UID "$uid" tidak ditemukan.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return _ProfileContentView(
      profile: profile,
      onBack: () => _handleBack(context),
      onEditTap: () => _openEditProfileSheet(profile),
    );
  }
}

class _UnauthenticatedView extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onLogin;

  const _UnauthenticatedView({
    required this.onBack,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, topPadding + 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          const Spacer(),
          const Icon(Icons.person_off_outlined, size: 52),
          const SizedBox(height: 12),
          const Text(
            'Anda belum masuk ke akun Shop Sphere.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onLogin,
            icon: const Icon(Icons.login_rounded),
            label: const Text('Masuk / Login'),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _ProfileContentView extends StatelessWidget {
  final ShopUserProfileData profile;
  final VoidCallback onBack;
  final VoidCallback onEditTap;

  const _ProfileContentView({
    required this.profile,
    required this.onBack,
    required this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topPadding = MediaQuery.of(context).padding.top;
    final activeRoleFlags = profile.roles.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              height: 205 + topPadding,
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
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.10),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: topPadding + 8,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                      tooltip: 'Kembali',
                    ),
                  ),
                  Material(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: onEditTap,
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.white,
                      ),
                      tooltip: 'Edit Profil',
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 20,
              bottom: -42,
              child: CircleAvatar(
                radius: 44,
                backgroundColor: theme.colorScheme.surface,
                child: CircleAvatar(
                  radius: 40,
                  backgroundImage: profile.photoUrl.isNotEmpty
                      ? NetworkImage(profile.photoUrl)
                      : null,
                  child: profile.photoUrl.isEmpty
                      ? const Icon(Icons.person_rounded, size: 38)
                      : null,
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: -20,
              child: FilledButton.tonalIcon(
                onPressed: onEditTap,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit Profil'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 54),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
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
                  _InfoItem(
                    'Email',
                    profile.email.isEmpty ? '-' : profile.email,
                  ),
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
            ],
          ),
        ),
      ],
    );
  }
}

class _EditShopUserProfileSheet extends StatefulWidget {
  final FirebaseDatabase database;
  final ShopUserProfileData profile;

  const _EditShopUserProfileSheet({
    required this.database,
    required this.profile,
  });

  @override
  State<_EditShopUserProfileSheet> createState() =>
      _EditShopUserProfileSheetState();
}

class _EditShopUserProfileSheetState extends State<_EditShopUserProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _photoUrlController;
  late final TextEditingController _bannerUrlController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _phoneController = TextEditingController(text: widget.profile.phone);
    _addressController = TextEditingController(text: widget.profile.address);
    _photoUrlController = TextEditingController(text: widget.profile.photoUrl);
    _bannerUrlController = TextEditingController(text: widget.profile.bannerUrl);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _photoUrlController.dispose();
    _bannerUrlController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await widget.database.ref('users/${widget.profile.uid}').update({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'photoUrl': _photoUrlController.text.trim(),
        'bannerUrl': _bannerUrlController.text.trim(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan profil: ${e.message ?? e.code}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan profil: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: bottomInset + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit Profil Pengguna',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. Telepon',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _photoUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL Foto Profil',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bannerUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL Banner Profil',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _isSaving ? null : _saveProfile,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan Perubahan'),
              ),
            ],
          ),
        ),
      ),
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