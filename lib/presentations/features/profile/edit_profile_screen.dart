import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/user_profile_body.dart';

/// Halaman edit profil pengguna lengkap dengan **Ganti Banner** dan
/// **Ganti Foto Profil** (hanya diizinkan pada `MatrixAppSource.shopSphere`).
class EditProfileScreen extends StatefulWidget {
  final UserProfileData? initialProfile;
  final MatrixAppSource appSource;

  const EditProfileScreen({
    super.key,
    this.initialProfile,
    this.appSource = MatrixAppSource.shopSphere,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final UnifiedService _unifiedService = UnifiedService.instance;
  final ImagePickerService _imagePickerService = imagePickerService;
  final ImgbbService _imgbbService = imgbbService;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _divisionController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  UserProfileData _profile = const UserProfileData();
  String _initialUsernameLower = '';
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  bool _isUploadingBanner = false;

  bool get _canEditPersonal => widget.appSource == MatrixAppSource.shopSphere;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute('/profile/edit');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'edit_profile_screen',
            screenClass: 'EditProfileScreen',
          )
          .catchError((_) {}),
    );

    if (widget.initialProfile != null) {
      _profile = widget.initialProfile!;
      _initialUsernameLower = _profile.username
          .trim()
          .toLowerCase()
          .replaceFirst(RegExp(r'^@+'), '');
      _syncControllers(_profile);
    } else {
      unawaited(_loadInitialProfile());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _roleController.dispose();
    _divisionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _syncControllers(UserProfileData data) {
    _nameController.text = data.displayName;
    _usernameController.text = data.username;
    _roleController.text = data.role;
    _divisionController.text = data.division;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _bioController.text = data.bio;
  }

  Future<void> _loadInitialProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw StateError('Sesi pengguna tidak ditemukan.');
      }

      final results = await Future.wait<DataSnapshot>([
        _db.ref('users/${user.uid}').get(),
        _db.ref('uid_access/${user.uid}').get(),
      ]);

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
        username: (userMap['username'] ?? userMap['usernameLower'] ?? '')
            .toString()
            .trim()
            .toLowerCase(),
        email: (userMap['email'] ?? user.email ?? '').toString(),
        role:
            (userMap['role'] ??
                    (divisionsList.isNotEmpty
                        ? 'Divisi ${divisionsList.join(', ')}'
                        : 'Member'))
                .toString(),
        division: divisionsList.isNotEmpty
            ? 'Divisi: ${divisionsList.join(', ')}'
            : (userMap['division'] ?? '-').toString(),
        phone:
            (userMap['phone'] ?? userMap['phoneNumber'] ?? user.phoneNumber ?? '')
                .toString(),
        bio: (userMap['bio'] ?? '').toString(),
        photoUrl: (userMap['photoUrl'] ?? user.photoURL)?.toString(),
        bannerUrl: userMap['bannerUrl']?.toString(),
        canEditPersonal: _canEditPersonal,
        canEditOrganization: false,
      );

      if (!mounted) return;
      setState(() {
        _profile = loaded;
        _initialUsernameLower = loaded.username
            .trim()
            .toLowerCase()
            .replaceFirst(RegExp(r'^@+'), '');
        _isLoading = false;
      });
      _syncControllers(loaded);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showCenterSnackBar(context, 'Gagal memuat profil: $e', isError: true);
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
        username: _profile.username,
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
            route: '/profile/edit',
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
      showCenterSnackBar(
        context,
        isBanner
            ? 'Banner profil berhasil diperbarui.'
            : 'Foto profil berhasil diperbarui.',
        isSuccess: true,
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
      showCenterSnackBar(context, 'Gagal mengunggah gambar: $e', isError: true);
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
      if (!mounted) return;
      showCenterSnackBar(
        context,
        isBanner
            ? 'Banner profil berhasil diperbarui.'
            : 'Foto profil berhasil diperbarui.',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Gagal memperbarui gambar: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingBanner = false;
          _isUploadingPhoto = false;
        });
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_canEditPersonal || _isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isSaving = true);
    try {
      final newName = _nameController.text.trim();
      final newUsernameLower = _usernameController.text
          .trim()
          .toLowerCase()
          .replaceFirst(RegExp(r'^@+'), '');
      final newPhone = _phoneController.text.trim();
      final newBio = _bioController.text.trim();
      final newEmail = _emailController.text.trim();
      final resolvedEmail = (newEmail.isNotEmpty ? newEmail : _profile.email)
          .trim()
          .toLowerCase();

      // Validasi & simpan index `usernames/<usernameLower> -> { uid, email }`.
      if (newUsernameLower.isNotEmpty &&
          newUsernameLower != _initialUsernameLower) {
        final existingSnap = await _db
            .ref('usernames/$newUsernameLower')
            .get();
        if (existingSnap.exists && existingSnap.value != null) {
          final existingVal = existingSnap.value;
          final existingUid = existingVal is Map
              ? existingVal['uid']?.toString().trim()
              : existingVal.toString().trim();
          if (existingUid != null &&
              existingUid.isNotEmpty &&
              existingUid != user.uid) {
            if (!mounted) return;
            setState(() => _isSaving = false);
            showCenterSnackBar(
              context,
              'Username @$newUsernameLower sudah digunakan pengguna lain.',
              isError: true,
            );
            return;
          }
        }
        await _db.ref('usernames/$newUsernameLower').set(<String, Object?>{
          'uid': user.uid,
          'username': newUsernameLower,
          if (resolvedEmail.isNotEmpty) 'email': resolvedEmail,
          'updatedAt': ServerValue.timestamp,
        });
      }

      if (_initialUsernameLower.isNotEmpty &&
          _initialUsernameLower != newUsernameLower) {
        await _db.ref('usernames/$_initialUsernameLower').remove();
      }

      final updates = <String, Object?>{
        'updatedAt': ServerValue.timestamp,
        'displayName': newName,
        'username': newUsernameLower,
        'usernameLower': newUsernameLower,
        'phoneNumber': newPhone,
        'bio': newBio,
        if (newEmail.isNotEmpty) 'email': newEmail,
      };

      await _db.ref('users/${user.uid}').update(updates);

      if (newName.isNotEmpty && newName != user.displayName) {
        await user.updateDisplayName(newName);
      }

      await _unifiedService.logEdit(
        app: widget.appSource,
        entity: 'user_profile',
        targetId: user.uid,
        summary: 'Perbarui profil pengguna',
      );

      final updated = UserProfileData(
        displayName: newName,
        username: newUsernameLower,
        email: newEmail.isNotEmpty ? newEmail : _profile.email,
        role: _profile.role,
        division: _profile.division,
        phone: newPhone,
        bio: newBio,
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
        _initialUsernameLower = newUsernameLower;
        _isSaving = false;
      });
      showCenterSnackBar(
        context,
        'Profil berhasil disimpan.',
        isSuccess: true,
      );
      Navigator.of(context).pop<UserProfileData>(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showCenterSnackBar(
        context,
        'Gagal menyimpan profil: $e',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isSaving || _isUploadingPhoto || _isUploadingBanner;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !_canEditPersonal
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Edit profil hanya tersedia melalui aplikasi Shop Sphere.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          : UserProfileBody(
              profile: _profile,
              appSource: widget.appSource,
              isEditing: true,
              isUploadingPhoto: _isUploadingPhoto,
              isUploadingBanner: _isUploadingBanner,
              canEditPersonal: _canEditPersonal,
              canEditOrganization: false,
              formKey: _formKey,
              displayNameController: _nameController,
              usernameController: _usernameController,
              roleController: _roleController,
              divisionController: _divisionController,
              emailController: _emailController,
              phoneController: _phoneController,
              bioController: _bioController,
              onPickPhoto: () => unawaited(_pickAndUploadMedia(isBanner: false)),
              onPickBanner: () => unawaited(_pickAndUploadMedia(isBanner: true)),
              onRefresh: _loadInitialProfile,
            ),
      bottomNavigationBar: (!_isLoading && _canEditPersonal)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: FilledButton.icon(
                  onPressed: isBusy ? null : () => unawaited(_saveChanges()),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
