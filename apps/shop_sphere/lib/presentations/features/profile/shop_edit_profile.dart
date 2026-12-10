import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'profile_form.dart';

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

  String _pickString(List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final val = widget.initialData[key];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return fallback;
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

      final ref = FirebaseDatabase.instance
          .ref('${widget.rtdbRootPath}/${widget.user.uid}');
      await ref.update({
        'displayName': formData.displayName,
        'username': formData.username,
        'phoneNumber': formData.phoneNumber,
        'photoUrl': formData.photoUrl,
        'bannerUrl': formData.bannerUrl,
        'address': formData.address,
        'bio': formData.bio,
        'email': widget.user.email ?? '',
        'updatedAt': ServerValue.timestamp,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan profil: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialValues = ProfileFormData(
      displayName: _pickString(
        ['displayName'],
        fallback: widget.user.displayName ?? '',
      ),
      username: _pickString(['username']),
      phoneNumber: _pickString(
        ['phoneNumber', 'phone', 'wa'],
        fallback: widget.user.phoneNumber ?? '',
      ),
      photoUrl: _pickString(
        ['photoUrl', 'photoURL', 'avatarUrl'],
        fallback: widget.user.photoURL ?? '',
      ),
      bannerUrl: _pickString(['bannerUrl', 'banerurl', 'banner_url']),
      address: _pickString(['address', 'alamat']),
      bio: _pickString(['bio', 'note']),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil'),
      ),
      body: ProfileForm(
        initialValues: initialValues,
        isSaving: _isSaving,
        onSubmit: _saveProfile,
      ),
    );
  }
}