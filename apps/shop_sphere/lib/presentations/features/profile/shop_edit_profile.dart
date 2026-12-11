import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/profile_form.dart';

class ShopEditProfile extends StatefulWidget {
  final User user;
  final Map<String, dynamic> initialData;
  final String rtdbRootPath;

  const ShopEditProfile({
    super.key,
    required this.user,
    required this.initialData,
    this.rtdbRootPath = 'users',
  });

  @override
  State<ShopEditProfile> createState() => _ShopEditProfileState();
}

class _ShopEditProfileState extends State<ShopEditProfile> {
  bool _isSaving = false;
  bool _isUploadingImage = false;

  String _pickString(List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final val = widget.initialData[key];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return fallback;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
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
      final File? resizedFile = await imagePickerService.pickSingleImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
      if (resizedFile == null) return null;

      final fileName =
          '${prefix}_${widget.user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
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
        source: 'ShopEditProfile._pickResizeAndUpload($prefix)',
        error: e,
        stackTrace: stack,
      );
      _showSnack('Gagal memproses/upload gambar: $e', isError: true);
      return null;
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _saveProfile(ProfileFormData formData) async {
    setState(() => _isSaving = true);
    try {
      await widget.user.updateDisplayName(
        formData.displayName.isNotEmpty ? formData.displayName : null,
      );
      if (formData.photoUrl.isNotEmpty) {
        await widget.user.updatePhotoURL(formData.photoUrl);
      }

      final payload = <String, Object?>{
        'displayName': formData.displayName,
        'username': formData.username,
        'phoneNumber': formData.phoneNumber,
        'photoUrl': formData.photoUrl,
        'bannerUrl': formData.bannerUrl,
        'address': formData.address,
        'bio': formData.bio,
        'email': widget.user.email ?? '',
        'updatedAt': ServerValue.timestamp,
      };

      // Menggunakan RtdbService untuk memperbarui node user di RTDB
      if (widget.rtdbRootPath == 'users') {
        await rtdbService.upsertUserProfile(widget.user.uid, payload);
      } else {
        await rtdbService.updateData(
          '${widget.rtdbRootPath}/${widget.user.uid}',
          payload,
        );
      }
      // Menggunakan RtdbService untuk memperbarui node user di RTDB
      if (widget.rtdbRootPath == 'users') {
        await rtdbService.upsertUserProfile(widget.user.uid, payload);
      } else {
        await rtdbService.updateData(
          '${widget.rtdbRootPath}/${widget.user.uid}',
          payload,
        );
      }

      // Sinkronkan indeks username -> email agar bisa login dengan username sebelum auth
      final String newUsername = formData.username.trim().toLowerCase();
      final String oldUsername = (widget.initialData['username'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final String userEmail =
          (widget.user.email ?? widget.initialData['email'] ?? '')
              .toString()
              .trim();

      if (newUsername.isNotEmpty && userEmail.isNotEmpty) {
        await rtdbService.updateData('usernames/$newUsername', {
          'email': userEmail,
          'uid': widget.user.uid,
        });
      }

      if (oldUsername.isNotEmpty && oldUsername != newUsername) {
        await rtdbService.removeData('usernames/$oldUsername');
      }
      if (!mounted) return;
      _showSnack('Profil berhasil diperbarui.');
      Navigator.of(context).pop();
    } catch (e, stack) {
      await rtdbService.logAppError(
        source: 'ShopEditProfile._saveProfile',
        error: e,
        stackTrace: stack,
      );
      _showSnack('Gagal menyimpan profil: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialValues = ProfileFormData(
      displayName: _pickString([
        'displayName',
      ], fallback: widget.user.displayName ?? ''),
      username: _pickString(['username']),
      phoneNumber: _pickString([
        'phoneNumber',
        'phone',
        'wa',
      ], fallback: widget.user.phoneNumber ?? ''),
      photoUrl: _pickString([
        'photoUrl',
        'photoURL',
        'avatarUrl',
      ], fallback: widget.user.photoURL ?? ''),
      bannerUrl: _pickString(['bannerUrl', 'banerurl', 'banner_url']),
      address: _pickString(['address', 'alamat']),
      bio: _pickString(['bio', 'note']),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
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
        onSubmit: _saveProfile,
      ),
    );
  }
}
