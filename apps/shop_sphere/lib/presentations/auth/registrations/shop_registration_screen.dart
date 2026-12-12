import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shop_sphere/presentations/features/profile/widgets/profile_form.dart';



class ShopUserRegistration extends StatefulWidget {
  final String? targetUid;
  final String? initialEmail;
  final String? initialDisplayName;
  final String? initialPhotoUrl;
  final VoidCallback? onRegistrationSuccess;

  const ShopUserRegistration({
    super.key,
    this.targetUid,
    this.initialEmail,
    this.initialDisplayName,
    this.initialPhotoUrl,
    this.onRegistrationSuccess,
  });

  @override
  State<ShopUserRegistration> createState() => _ShopUserRegistrationState();
}

class _ShopUserRegistrationState extends State<ShopUserRegistration> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isSaving = false;
  bool _isUploadingImage = false;

  User? get _currentUser => _auth.currentUser;

  String get _effectiveUid {
    if (widget.targetUid != null && widget.targetUid!.trim().isNotEmpty) {
      return widget.targetUid!.trim();
    }
    return _currentUser?.uid ?? '';
  }

  String get _effectiveEmail {
    final fromAuth = _currentUser?.email?.trim();
    if (fromAuth != null && fromAuth.isNotEmpty) return fromAuth;
    return widget.initialEmail?.trim() ?? '';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<ImageSource?> _askImageSource() async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _pickResizeAndUpload({
    required String prefix,
    required int imageQuality,
    required double maxWidth,
    required double maxHeight,
  }) async {
    final source = await _askImageSource();
    if (source == null || !mounted) return null;

    setState(() => _isUploadingImage = true);
    try {
      final uidForName = _effectiveUid.isNotEmpty ? _effectiveUid : 'guest';
      final File? resizedFile = await imagePickerService.pickSingleImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (resizedFile == null) return null;

      final fileName =
          '${prefix}_${uidForName}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ImgbbUploadResult uploadResult = await imgbbService.uploadFile(
        resizedFile,
        fileName: fileName,
      );

      _showSnack('Gambar berhasil diupload ke ImgBB.');
      return uploadResult.displayUrl.isNotEmpty
          ? uploadResult.displayUrl
          : uploadResult.url;
    } catch (e, stack) {
      await rtdbService.logAppError(
        source: 'ShopUserRegistration._pickResizeAndUpload($prefix)',
        error: e,
        stackTrace: stack,
      );
      _showSnack('Gagal memproses/upload gambar: $e', isError: true);
      return null;
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _submitRegistration(ProfileFormData formData) async {
    final uid = _effectiveUid;
    if (uid.isEmpty) {
      _showSnack(
        'Sesi pengguna tidak ditemukan. Silakan login kembali.',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final user = _currentUser;
      if (user != null) {
        if (formData.displayName.isNotEmpty) {
          await user.updateDisplayName(formData.displayName);
        }
        if (formData.photoUrl.isNotEmpty) {
          await user.updatePhotoURL(formData.photoUrl);
        }
      }

      final normalizedUsername = formData.username.trim().toLowerCase();
      final effectiveEmail = _effectiveEmail;

      final payload = <String, Object?>{
        'uid': uid,
        'displayName': formData.displayName,
        'username': normalizedUsername,
        'phoneNumber': formData.phoneNumber,
        'photoUrl': formData.photoUrl,
        'bannerUrl': formData.bannerUrl,
        'address': formData.address,
        'bio': formData.bio,
        'email': effectiveEmail,
        'status': 'Aktif',
        'isShopMember': true,
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
        'lastLoginAt': ServerValue.timestamp,
      };

      await rtdbService.upsertUserProfile(uid, payload);

      if (normalizedUsername.isNotEmpty && effectiveEmail.isNotEmpty) {
        await rtdbService.updateData('usernames/$normalizedUsername', {
          'email': effectiveEmail,
          'uid': uid,
        });
      }

      unawaited(crashlyticsService.setUserIdentifier(uid));
      unawaited(crashlyticsService.setCustomKey('app_name', 'shop_sphere'));
      unawaited(
        crashlyticsService.log(
          'ShopUserRegistration: registrasi profil sukses ($uid)',
        ),
      );

      if (!mounted) return;
      _showSnack('Pendaftaran profil berhasil disimpan.');

      if (widget.onRegistrationSuccess != null) {
        widget.onRegistrationSuccess!.call();
      } else {
        AppNavigation.goToHome(context);
      }
    } catch (e, stack) {
      await rtdbService.logAppError(
        source: 'ShopUserRegistration._submitRegistration',
        error: e,
        stackTrace: stack,
      );
      _showSnack('Gagal menyimpan pendaftaran: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialValues = ProfileFormData(
      displayName: widget.initialDisplayName?.trim().isNotEmpty == true
          ? widget.initialDisplayName!.trim()
          : (_currentUser?.displayName ?? ''),
      username: '',
      phoneNumber: _currentUser?.phoneNumber ?? '',
      photoUrl: widget.initialPhotoUrl?.trim().isNotEmpty == true
          ? widget.initialPhotoUrl!.trim()
          : (_currentUser?.photoURL ?? ''),
      bannerUrl: '',
      address: '',
      bio: '',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lengkapi Profil'),
      ),
      body: ProfileForm(
        initialValues: initialValues,
        isSaving: _isSaving,
        isUploadingImage: _isUploadingImage,
        onPickAndUploadPhoto: () => _pickResizeAndUpload(
          prefix: 'avatar',
          imageQuality: 75,
          maxWidth: 512,
          maxHeight: 512,
        ),
        onPickAndUploadBanner: () => _pickResizeAndUpload(
          prefix: 'banner',
          imageQuality: 75,
          maxWidth: 1280,
          maxHeight: 720,
        ),
        onSubmit: _submitRegistration,
      ),
    );
  }
}