import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/profile_appbar.dart';
import 'widgets/user_profile_body.dart';

class UserProfileScreen extends StatefulWidget {
  final String usersPath;
  final MatrixAppSource appSource;
  final bool isOwner;
  final PortalAccessPolicy? accessPolicy;
  final VoidCallback? onOpenCompanyProfile;

  const UserProfileScreen({
    super.key,
    this.usersPath = 'users',
    this.appSource = MatrixAppSource.matrixSphere,
    this.isOwner = false,
    this.accessPolicy,
    this.onOpenCompanyProfile,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;
  final ImagePickerService _imagePickerService = imagePickerService;
  final ImgbbService _imgbbService = ImgbbService();

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayNameController;
  late final TextEditingController _roleController;
  late final TextEditingController _divisionController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;

  UserProfileData _profile = const UserProfileData();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  bool _isUploadingBanner = false;
  bool _isEditing = false;
  String? _errorMessage;

  PortalAccessPolicy get _policy =>
      widget.accessPolicy ??
      PortalAccessPolicy(appSource: widget.appSource, isOwner: widget.isOwner);

  bool get _canEditPersonal => _policy.canEditPersonalProfile;
  bool get _canEditOrganization => _policy.canEditOrganizationMembers;
  bool get _canEditAny => _canEditPersonal || _canEditOrganization;
  bool get _isBusy => _isLoading || _isSaving;

  void _resetDraftControllers() {
    _syncControllers(_profile);
  }

  void _toggleEdit() {
    if (!_canEditAny || _isBusy) return;

    final nextEditing = !_isEditing;
    setState(() => _isEditing = nextEditing);

    if (!nextEditing) {
      _resetDraftControllers();
    }

    unawaited(
      _unifiedService
          .logEvent(
            appKey: _policy.appSource.key,
            appLabel: _policy.appSource.label,
            eventName: nextEditing
                ? 'profile_edit_started'
                : 'profile_edit_cancelled',
            params: <String, Object?>{'is_shop_portal': _policy.isShopPortal},
          )
          .catchError((_) {}),
    );
  }

  void _openCompanyProfile() {
    if (!_policy.canEditCompanyProfile) return;

    if (widget.onOpenCompanyProfile != null) {
      widget.onOpenCompanyProfile!();
      return;
    }

    _showSnackBar('Profil perusahaan belum dikonfigurasi pada rute ini.');
  }

  @override
  void initState() {
    super.initState();
    _displayNameController = TextEditingController();
    _roleController = TextEditingController();
    _divisionController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _bioController = TextEditingController();

    final activeSource = _policy.appSource;
    _unifiedService.setCurrentRoute('/profile');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: activeSource.key,
            appLabel: activeSource.label,
            screenName: 'user_profile_screen',
            screenClass: 'UserProfileScreen',
          )
          .catchError((_) {}),
    );
    unawaited(_loadProfile());
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _roleController.dispose();
    _divisionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _syncControllers(UserProfileData data) {
    _displayNameController.text = data.displayName;
    _roleController.text = data.role;
    _divisionController.text = data.division;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _bioController.text = data.bio;
  }

  String? _resolveUid() {
    final authUid = FirebaseAuth.instance.currentUser?.uid.trim();
    if (authUid != null && authUid.isNotEmpty) return authUid;
    final rtdbUid = (rtdbService.currentUid ?? '').trim();
    return rtdbUid.isNotEmpty ? rtdbUid : null;
  }

  void _recordError(Object error, StackTrace stackTrace, String reason) {
    unawaited(
      _unifiedService
          .recordCrash(
            app: _policy.appSource,
            error: error,
            stackTrace: stackTrace,
            reason: reason,
            fatal: false,
            extra: <String, dynamic>{
              'screen': 'user_profile_screen',
              'users_path': widget.usersPath,
              'app_source': _policy.appSource.key,
              'can_edit_personal': _canEditPersonal,
              'can_edit_organization': _canEditOrganization,
            },
          )
          .catchError((_) {}),
    );
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      final uid = _resolveUid();
      Map<String, dynamic> raw = const <String, dynamic>{};

      if (uid != null) {
        final loadedMap = await rtdbService.getMap('${widget.usersPath}/$uid');
        if (loadedMap != null) {
          raw = loadedMap;
        }
      }

      final photoUrl = (raw['photoUrl'] ?? raw['photo_url'] ?? user?.photoURL)
          ?.toString()
          .trim();
      final bannerUrl = (raw['bannerUrl'] ?? raw['banner_url'])
          ?.toString()
          .trim();

      final loaded = UserProfileData(
        displayName:
            (raw['displayName'] ??
                    raw['display_name'] ??
                    user?.displayName ??
                    '')
                .toString()
                .trim(),
        email: (raw['email'] ?? user?.email ?? '').toString().trim(),
        role: (raw['role'] ?? 'Member').toString().trim(),
        division: (raw['division'] ?? '-').toString().trim(),
        phone: (raw['phoneNumber'] ?? raw['phone'] ?? '').toString().trim(),
        bio: (raw['bio'] ?? '').toString().trim(),
        photoUrl: (photoUrl != null && photoUrl.isNotEmpty) ? photoUrl : null,
        bannerUrl: (bannerUrl != null && bannerUrl.isNotEmpty)
            ? bannerUrl
            : null,
        canEditPersonal: _canEditPersonal,
        canEditOrganization: _canEditOrganization,
      );

      if (!mounted) return;
      setState(() {
        _profile = loaded;
        _syncControllers(loaded);
        _isLoading = false;
      });
    } catch (e, st) {
      _recordError(e, st, 'Gagal memuat profil pengguna');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil pengguna: $e';
      });
    }
  }

  Future<String?> _uploadToImgbb(File file) async {
    final dynamic service = _imgbbService;
    final dynamic result = await service.uploadImage(file);
    if (result is String) return result;
    if (result is Map && result['url'] != null) {
      return result['url'].toString();
    }
    try {
      return result?.url?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAndUploadMedia({required bool isBanner}) async {
    if (!_canEditPersonal) {
      _showSnackBar(
        'Perubahan foto/banner profil hanya diizinkan di Shop Sphere.',
        isError: true,
      );
      return;
    }

    final uid = _resolveUid();
    if (uid == null) {
      _showSnackBar('Sesi pengguna tidak ditemukan.', isError: true);
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil Foto Kamera'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    setState(() {
      if (isBanner) {
        _isUploadingBanner = true;
      } else {
        _isUploadingPhoto = true;
      }
    });

    try {
      final pickedFile = await _imagePickerService.pickSingleImage(
        source: source,
        imageQuality: 85,
        maxWidth: isBanner ? 1600 : 900,
        maxHeight: isBanner ? 900 : 900,
      );
      if (pickedFile == null) return;

      final uploadedUrl = await _uploadToImgbb(pickedFile);
      if (uploadedUrl == null || uploadedUrl.trim().isEmpty) {
        throw Exception('URL hasil unggahan ImgBB kosong');
      }

      final cleanUrl = uploadedUrl.trim();
      final fieldKey = isBanner ? 'bannerUrl' : 'photoUrl';

      await rtdbService.updateData(
        '${widget.usersPath}/$uid',
        <String, Object?>{
          fieldKey: cleanUrl,
          'updatedAt': DateTime.now().toIso8601String(),
        },
      );

      if (!isBanner) {
        try {
          await FirebaseAuth.instance.currentUser?.updatePhotoURL(cleanUrl);
        } catch (_) {}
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
          photoUrl: isBanner ? _profile.photoUrl : cleanUrl,
          bannerUrl: isBanner ? cleanUrl : _profile.bannerUrl,
          canEditPersonal: _canEditPersonal,
          canEditOrganization: _canEditOrganization,
        );
      });

      final activeSource = _policy.appSource;
      unawaited(
        _unifiedService
            .logEvent(
              appKey: activeSource.key,
              appLabel: activeSource.label,
              eventName: isBanner ? 'user_banner_updated' : 'user_photo_updated',
              params: <String, Object?>{'uid': uid},
            )
            .catchError((_) {}),
      );

      unawaited(
        _unifiedService
            .logEdit(
              app: activeSource,
              entity: 'user_profile',
              targetId: uid,
              summary: isBanner ? 'Update banner profil' : 'Update foto profil',
              changes: <String, dynamic>{fieldKey: cleanUrl},
            )
            .catchError((_) {}),
      );

      _showSnackBar(
        isBanner ? 'Banner profil diperbarui.' : 'Foto profil diperbarui.',
      );
    } catch (e, st) {
      _recordError(
        e,
        st,
        isBanner ? 'Gagal upload banner profil' : 'Gagal upload foto profil',
      );
      _showSnackBar('Gagal mengunggah gambar: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          if (isBanner) {
            _isUploadingBanner = false;
          } else {
            _isUploadingPhoto = false;
          }
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_canEditAny) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final uid = _resolveUid();
    if (uid == null) {
      _showSnackBar('Sesi pengguna tidak ditemukan.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updated = UserProfileData(
        displayName: _canEditPersonal
            ? _displayNameController.text.trim()
            : _profile.displayName,
        email: _canEditPersonal ? _emailController.text.trim() : _profile.email,
        role: _canEditOrganization
            ? (_roleController.text.trim().isEmpty
                  ? 'Member'
                  : _roleController.text.trim())
            : _profile.role,
        division: _canEditOrganization
            ? (_divisionController.text.trim().isEmpty
                  ? '-'
                  : _divisionController.text.trim())
            : _profile.division,
        phone: _canEditPersonal ? _phoneController.text.trim() : _profile.phone,
        bio: _canEditPersonal ? _bioController.text.trim() : _profile.bio,
        photoUrl: _profile.photoUrl,
        bannerUrl: _profile.bannerUrl,
        canEditPersonal: _canEditPersonal,
        canEditOrganization: _canEditOrganization,
      );

      final payload = <String, Object?>{
        'updatedAt': DateTime.now().toIso8601String(),
      };
      final changes = <String, dynamic>{};

      if (_canEditPersonal) {
        payload['displayName'] = updated.displayName;
        payload['email'] = updated.email;
        payload['phoneNumber'] = updated.phone;
        payload['bio'] = updated.bio;
        changes['displayName'] = updated.displayName;
        changes['email'] = updated.email;
        changes['phoneNumber'] = updated.phone;
        changes['bio'] = updated.bio;
      }

      if (_canEditOrganization) {
        payload['role'] = updated.role;
        payload['division'] = updated.division;
        changes['role'] = updated.role;
        changes['division'] = updated.division;
      }

      await rtdbService.updateData('${widget.usersPath}/$uid', payload);

      if (_canEditPersonal && updated.displayName.isNotEmpty) {
        try {
          await FirebaseAuth.instance.currentUser?.updateDisplayName(
            updated.displayName,
          );
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _profile = updated;
        _syncControllers(updated);
        _isEditing = false;
        _isSaving = false;
      });

      final activeSource = _policy.appSource;
      unawaited(
        _unifiedService
            .logEvent(
              appKey: activeSource.key,
              appLabel: activeSource.label,
              eventName: 'user_profile_saved',
              params: <String, Object?>{
                'uid': uid,
                'edited_personal': _canEditPersonal,
                'edited_organization': _canEditOrganization,
              },
            )
            .catchError((_) {}),
      );

      unawaited(
        _unifiedService
            .logEdit(
              app: activeSource,
              entity: 'user_profile',
              targetId: uid,
              summary: _canEditPersonal
                  ? 'Simpan profil pengguna'
                  : 'Simpan data organisasi pengguna',
              changes: changes,
            )
            .catchError((_) {}),
      );

      _showSnackBar(
        _canEditPersonal
            ? 'Profil pengguna berhasil disimpan.'
            : 'Data divisi/role berhasil disimpan.',
      );
    } catch (e, st) {
      _recordError(e, st, 'Gagal menyimpan profil pengguna');
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menyimpan perubahan: $e', isError: true);
    }
  }

  Future<void> _exportTelemetry() async {
    try {
      final uid = _resolveUid();
      final activeSource = _policy.appSource;
      final jsonContent = await _unifiedService.exportTelemetryJson(
        app: activeSource,
        screen: 'user_profile_screen',
        uid: uid,
        limit: 30,
      );
      final savedPath = await downloadTelemetryFile(
        fileName: 'user_profile_telemetry.json',
        content: jsonContent,
      );

      unawaited(
        _unifiedService
            .logEvent(
              appKey: activeSource.key,
              appLabel: activeSource.label,
              eventName: 'user_profile_telemetry_exported',
              params: <String, Object?>{'uid': uid ?? ''},
            )
            .catchError((_) {}),
      );

      _showSnackBar('Telemetri disimpan: $savedPath');
    } catch (e, st) {
      _recordError(e, st, 'Gagal ekspor telemetri profil pengguna');
      _showSnackBar('Gagal mengekspor telemetri: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isSaving || _isUploadingPhoto || _isUploadingBanner;

    return Scaffold(
      appBar: ProfileAppBar(
        isEditing: _isEditing && _canEditAny,
        isBusy: isBusy,
        policy: _policy,
        canEditPersonal: _policy.canEditPersonalProfile,
        canEditOrganization: _policy.canEditOrganizationMembers,
        onOpenCompanyProfile: _policy.canEditCompanyProfile
            ? _openCompanyProfile
            : null,
        onToggleEdit: _toggleEdit,
        onRefresh: () => unawaited(_loadProfile()),
        onExportTelemetry: _policy.canExportTelemetry ? _exportTelemetry : null,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => unawaited(_loadProfile()),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : UserProfileBody(
              profile: _profile,
              isEditing: _isEditing && _canEditAny,
              isUploadingPhoto: _isUploadingPhoto,
              isUploadingBanner: _isUploadingBanner,
              canEditPersonal: _canEditPersonal,
              canEditOrganization: _canEditOrganization,
              formKey: _formKey,
              displayNameController: _displayNameController,
              roleController: _roleController,
              divisionController: _divisionController,
              emailController: _emailController,
              phoneController: _phoneController,
              bioController: _bioController,
              onPickPhoto: () =>
                  unawaited(_pickAndUploadMedia(isBanner: false)),
              onPickBanner: () =>
                  unawaited(_pickAndUploadMedia(isBanner: true)),
              onRefresh: _loadProfile,
            ),
      bottomNavigationBar: (_isEditing && _canEditAny)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: FilledButton.icon(
                  onPressed: isBusy ? null : () => unawaited(_saveProfile()),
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
                  label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Profil'),
                ),
              ),
            )
          : null,
    );
  }
}
