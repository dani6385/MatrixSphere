import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/profile_appbar.dart';
import 'widgets/user_profile_body.dart';

class UserProfileScreen extends StatefulWidget {
  final MatrixAppSource appSource;
  final String companyProfileRoute;
  final String loginRoute;
  final VoidCallback? onOpenWallet;

  const UserProfileScreen({
    super.key,
    this.appSource = MatrixAppSource.matrixSphere,
    this.companyProfileRoute = AppRoutes.companyProfile,
    this.loginRoute = '/login',
    this.onOpenWallet,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final UnifiedService _unifiedService = UnifiedService.instance;
  final ImagePickerService _imagePickerService = imagePickerService;
  final ImgbbService _imgbbService = imgbbService;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _divisionController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  UserProfileData _profile = const UserProfileData();
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  bool _isUploadingBanner = false;
  bool _canEditPersonal = false;
  bool _canEditOrganization = false;
  String? _primaryShopId;
  String? _employeeId;
  String? _errorMessage;

  /// Edit profil pribadi hanya diizinkan pada Shop Sphere.
  /// Aplikasi admin_mikrotik, seller_sphere, client_connectivity, dan
  /// matrix_sphere bersifat read-only.
  bool get _canEditPersonalProfile =>
      widget.appSource == MatrixAppSource.shopSphere;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute('/profile');
    unawaited(
      _unifiedService.logScreenView(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        screenName: 'user_profile_screen',
        screenClass: 'UserProfileScreen',
      ),
    );
    unawaited(_loadProfile());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _divisionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _syncControllers(UserProfileData data) {
    _nameController.text = data.displayName;
    _roleController.text = data.role;
    _divisionController.text = data.division;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _bioController.text = data.bio;
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw StateError('Sesi pengguna tidak ditemukan.');
      }

      final results = await Future.wait<DataSnapshot>([
        _db.ref('users/${user.uid}').get(),
        _db.ref('uid_access/${user.uid}').get(),
      ]);

      Map<String, dynamic> walletMap = const <String, dynamic>{};
      try {
        final walletSnap = await _db.ref('wallets/${user.uid}').get();
        if (walletSnap.value is Map) {
          walletMap = Map<String, dynamic>.from(walletSnap.value as Map);
        }
      } catch (_) {
        // Node `wallets/$uid` opsional / rules mungkin belum di-deploy; fallback 0.
      }

      final rawBalance = walletMap['balance'] ?? walletMap['balanceIdr'];
      final num resolvedBalance = switch (rawBalance) {
        num n => n,
        String s => num.tryParse(s.trim()) ?? 0,
        _ => 0,
      };
      final rawCurrency = walletMap['currency']?.toString().trim();
      final resolvedCurrency =
          (rawCurrency != null && rawCurrency.isNotEmpty)
              ? rawCurrency.toUpperCase()
              : 'IDR';
      final rawUpdatedAt = walletMap['updatedAt'];
      final int? resolvedUpdatedAt = switch (rawUpdatedAt) {
        int i => i,
        num n => n.toInt(),
        String s => int.tryParse(s.trim()),
        _ => null,
      };

      final userMap = results[0].value is Map
          ? Map<String, dynamic>.from(results[0].value as Map)
          : <String, dynamic>{};
      final accessMap = results[1].value is Map
          ? Map<String, dynamic>.from(results[1].value as Map)
          : <String, dynamic>{};

      final divisionsRaw = accessMap['divisions'];
      final divisionsList = switch (divisionsRaw) {
        List list => list.map((e) => e.toString()).toList(),
        Map map =>
          map.entries
              .where((e) => e.value == true)
              .map((e) => e.key.toString())
              .toList(),
        _ => const <String>[],
      };

      final loaded = UserProfileData(
        displayName:
            (userMap['displayName'] ??
                    userMap['name'] ??
                    user.displayName ??
                    '')
                .toString(),
        email: (userMap['email'] ?? user.email ?? '').toString(),
        role: (userMap['role'] ?? accessMap['matrixRole'] ?? 'Member')
            .toString(),
        division: divisionsList.isNotEmpty
            ? 'Divisi: ${divisionsList.join(', ')}'
            : (userMap['division'] ?? '-').toString(),
        phone: (userMap['phone'] ?? userMap['phoneNumber'] ?? user.phoneNumber ?? '').toString(),
        bio: (userMap['bio'] ?? '').toString(),
        photoUrl: (userMap['photoUrl'] ?? user.photoURL)?.toString(),
        bannerUrl: userMap['bannerUrl']?.toString(),
        balance: resolvedBalance,
        currency: resolvedCurrency,
        balanceUpdatedAt: resolvedUpdatedAt,
        canEditPersonal: _canEditPersonalProfile,
        // Profil pribadi TIDAK boleh mengubah data pekerja (role/divisi).
        // Seluruh perubahan akses pekerja hanya dilakukan lewat WorkList / Management.
        canEditOrganization: false,
      );

      final loadedShopId =
          (accessMap['primaryShopId'] ?? userMap['primaryShopId'])
              ?.toString()
              .trim();
      final loadedEmpId = accessMap['matrixEmployeeId']?.toString().trim();

      if (!mounted) return;
      setState(() {
        _profile = loaded;
        _primaryShopId =
            (loadedShopId != null && loadedShopId.isNotEmpty)
                ? loadedShopId
                : null;
        _employeeId =
            (loadedEmpId != null && loadedEmpId.isNotEmpty)
                ? loadedEmpId
                : null;
        _canEditPersonal = loaded.canEditPersonal;
        _canEditOrganization = false;
        _isLoading = false;
      });
      _syncControllers(loaded);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil: $e';
      });
    }
  }

  void _showMyQrDialog() {
    final user = _auth.currentUser;
    if (user == null) return;
    final payload = buildUserQrPayload(
      uid: user.uid,
      employeeId: _employeeId,
      shopId: _primaryShopId,
      name: _profile.displayName.trim().isNotEmpty
          ? _profile.displayName.trim()
          : user.displayName,
    );
    unawaited(
      QrCodeCard.showQrDialog(
        context,
        data: payload,
        title: 'QR UID Saya',
        subtitle: 'Tunjukkan QR ini untuk dipindai admin Seller / Matrix '
            'atau saat transaksi.',
        copyValue: user.uid,
        copyLabel: 'Salin UID',
      ),
    );
  }

  Future<void> _toggleEditOrSave() async {
    if (!_canEditPersonal) return;
    if (!_isEditing) {
      _syncControllers(_profile);
      setState(() => _isEditing = true);
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final newName = _nameController.text.trim();
      final newPhone = _phoneController.text.trim();
      final newBio = _bioController.text.trim();
      final newEmail = _emailController.text.trim();

      // Hanya field pribadi yang boleh diubah dari UserProfile.
      // Field pekerja (role, division, divisions, matrixRole, dll.) dikunci
      // dan hanya dapat dikelola dari WorkListScreen / ManagementScreen.
      final updates = <String, Object?>{
        'updatedAt': ServerValue.timestamp,
        if (_canEditPersonal) ...{
          'displayName': newName,
          'phoneNumber': newPhone,
          'bio': newBio,
          if (newEmail.isNotEmpty) 'email': newEmail,
        },
      };

      await _db.ref('users/${user.uid}').update(updates);

      if (_canEditPersonal &&
          newName.isNotEmpty &&
          newName != user.displayName) {
        await user.updateDisplayName(newName);
      }

      await _unifiedService.logEdit(
        app: widget.appSource,
        entity: 'user_profile',
        targetId: user.uid,
        summary: 'Perbarui profil pengguna',
      );

      final updated = UserProfileData(
        displayName: _canEditPersonal ? newName : _profile.displayName,
        email: _canEditPersonal && newEmail.isNotEmpty
            ? newEmail
            : _profile.email,
        role: _profile.role,
        division: _profile.division,
        phone: _canEditPersonal ? newPhone : _profile.phone,
        bio: _canEditPersonal ? newBio : _profile.bio,
        photoUrl: _profile.photoUrl,
        bannerUrl: _profile.bannerUrl,
        balance: _profile.balance,
        currency: _profile.currency,
        balanceUpdatedAt: _profile.balanceUpdatedAt,
        canEditPersonal: _canEditPersonal,
        canEditOrganization: false,
      );

      if (!mounted) return;
      setState(() {
        _profile = updated;
        _isEditing = false;
        _isSaving = false;
      });
      _syncControllers(updated);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Profil berhasil disimpan.')),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal menyimpan profil: $e')));
    }
  }

  Future<String?> _uploadXFileToImgbb(
    XFile xFile, {
    required String fileName,
  }) async {
    final ImgbbUploadResult result = await _imgbbService.uploadXFile(
      xFile,
      fileName: fileName,
    );
    final url = result.displayUrl.trim().isNotEmpty
        ? result.displayUrl.trim()
        : result.url.trim();
    return url.isEmpty ? null : url;
  }

  Future<void> _saveImageUrl({
    required User user,
    required bool isBanner,
    required String url,
    required String source,
  }) async {
    final field = isBanner ? 'bannerUrl' : 'photoUrl';
    await _db.ref('users/${user.uid}').update({
      field: url,
      'updatedAt': ServerValue.timestamp,
    });

    if (!isBanner && url.isNotEmpty) {
      await user.updatePhotoURL(url);
    }

    if (!mounted) return;
    setState(() {
      _profile = UserProfileData(
        displayName: _profile.displayName,
        email: _profile.email,
        role: _profile.role,
        division: _profile.division,
        phone: _profile.phone,
        bio: _profile.bio,
        photoUrl: isBanner ? _profile.photoUrl : url,
        bannerUrl: isBanner ? url : _profile.bannerUrl,
        balance: _profile.balance,
        currency: _profile.currency,
        balanceUpdatedAt: _profile.balanceUpdatedAt,
        canEditPersonal: _profile.canEditPersonal,
        canEditOrganization: _profile.canEditOrganization,
      );
    });

    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: isBanner
                ? 'user_banner_updated'
                : 'user_photo_updated',
            route: '/profile',
            params: <String, Object?>{'uid': user.uid, 'source': source},
          )
          .catchError((_) {}),
    );
  }

  Future<void> _pickAndUploadMedia({required bool isBanner}) async {
    if (!_canEditPersonal ||
        _isSaving ||
        _isUploadingPhoto ||
        _isUploadingBanner) {
      return;
    }
    final user = _auth.currentUser;
    if (user == null) return;

    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(sheetContext).pop('gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil Foto Kamera'),
              onTap: () => Navigator.of(sheetContext).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: const Text('Masukkan URL Manual'),
              onTap: () => Navigator.of(sheetContext).pop('url'),
            ),
          ],
        ),
      ),
    );

    if (action == null || !mounted) return;
    if (action == 'url') {
      await _promptImageUrl(isBanner: isBanner);
      return;
    }

    final source = action == 'camera'
        ? ImageSource.camera
        : ImageSource.gallery;
    final mediaType = isBanner ? 'banner' : 'photo';

    setState(() {
      if (isBanner) {
        _isUploadingBanner = true;
      } else {
        _isUploadingPhoto = true;
      }
    });

    try {
      final XFile? pickedFile = await _imagePickerService.pickSingleXFile(
        source: source,
        imageQuality: 85,
        maxWidth: isBanner ? 1600 : 900,
        maxHeight: 900,
      );
      if (pickedFile == null) return;

      final fileName =
          'user_${mediaType}_${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final uploadedUrl = await _uploadXFileToImgbb(
        pickedFile,
        fileName: fileName,
      );
      if (uploadedUrl == null || uploadedUrl.trim().isEmpty) {
        throw Exception('URL hasil unggahan ImgBB kosong');
      }

      await _saveImageUrl(
        user: user,
        isBanner: isBanner,
        url: uploadedUrl.trim(),
        source: source.name,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isBanner
                  ? 'Banner profil berhasil diperbarui.'
                  : 'Foto profil berhasil diperbarui.',
            ),
          ),
        );
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.error,
              message: 'Gagal unggah $mediaType profil ke ImgBB: $e',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal mengunggah gambar: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingBanner = false;
          _isUploadingPhoto = false;
        });
      }
    }
  }

  Future<void> _promptImageUrl({required bool isBanner}) async {
    if (!_canEditPersonal) return;
    final user = _auth.currentUser;
    if (user == null) return;

    final controller = TextEditingController(
      text: isBanner ? (_profile.bannerUrl ?? '') : (_profile.photoUrl ?? ''),
    );

    final url = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isBanner ? 'URL Banner Profil' : 'URL Foto Profil'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            hintText: 'https://...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogCtx).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (url == null) return;

    setState(() {
      if (isBanner) {
        _isUploadingBanner = true;
      } else {
        _isUploadingPhoto = true;
      }
    });

    try {
      await _saveImageUrl(
        user: user,
        isBanner: isBanner,
        url: url,
        source: 'manual_url',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Gagal memperbarui gambar: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingBanner = false;
          _isUploadingPhoto = false;
        });
      }
    }
  }

  Future<void> _exportTelemetry() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final uid = _auth.currentUser?.uid;
      final jsonStr = await _unifiedService.exportTelemetryJson(
        app: widget.appSource,
        screen: 'user_profile_screen',
        uid: uid,
        limit: 30,
      );

      final fileName =
          'profile_telemetry_${widget.appSource.key}_${DateTime.now().millisecondsSinceEpoch}.json';
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(jsonEncode(jsonDecode(jsonStr)), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Telemetri Profil ${widget.appSource.label}',
        ),
      );
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: e.toString()));
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal mengekspor telemetri: $e')),
        );
    }
  }


  @override
  Widget build(BuildContext context) {
    final isBusy =
        _isLoading || _isSaving || _isUploadingPhoto || _isUploadingBanner;

    return Scaffold(
      appBar: ProfileAppBar(
        title: 'Profil Pengguna',
        isEditing: _canEditPersonal && _isEditing,
        isBusy: isBusy,
        canEditPersonal: _canEditPersonal && !_isLoading,
        canEditOrganization: _canEditOrganization,
        onToggleEdit: () {
          if (!_canEditPersonal) return;
          if (_isEditing) {
            _syncControllers(_profile);
            setState(() => _isEditing = false);
          } else {
            unawaited(_toggleEditOrSave());
          }
        },
        onOpenCompanyProfile: () => context.push(widget.companyProfileRoute),
        onRefresh: () => unawaited(_loadProfile()),
        onExportTelemetry: () => unawaited(_exportTelemetry()),
      ),
      floatingActionButton: (_canEditPersonal && _isEditing)
          ? FloatingActionButton.extended(
              onPressed: _isSaving
                  ? null
                  : () => unawaited(_toggleEditOrSave()),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => unawaited(_loadProfile()),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : UserProfileBody(
              profile: _profile,
              appSource: widget.appSource,
              isEditing: _canEditPersonal && _isEditing,
              isUploadingPhoto: _isUploadingPhoto,
              isUploadingBanner: _isUploadingBanner,
              canEditPersonal: _canEditPersonal,
              canEditOrganization: _canEditOrganization,
              formKey: _formKey,
              displayNameController: _nameController,
              roleController: _roleController,
              divisionController: _divisionController,
              emailController: _emailController,
              phoneController: _phoneController,
              bioController: _bioController,
              onPickPhoto: () => unawaited(_pickAndUploadMedia(isBanner: false)),
              onPickBanner: () => unawaited(_pickAndUploadMedia(isBanner: true)),
              onShowQr: _auth.currentUser != null ? _showMyQrDialog : null,
              onOpenWallet: widget.onOpenWallet ??
                  () => context.push(AppRoutes.wallet),
              onRefresh: _loadProfile,
            ),
    );
  }
}
