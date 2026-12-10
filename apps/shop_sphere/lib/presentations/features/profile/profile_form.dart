import 'package:flutter/material.dart';

class ProfileFormData {
  final String displayName;
  final String username;
  final String phoneNumber;
  final String photoUrl;
  final String bannerUrl;
  final String address;
  final String bio;

  const ProfileFormData({
    required this.displayName,
    required this.username,
    required this.phoneNumber,
    required this.photoUrl,
    required this.bannerUrl,
    required this.address,
    required this.bio,
  });
}

class ProfileForm extends StatefulWidget {
  final ProfileFormData initialValues;
  final bool isSaving;
  final Future<void> Function(ProfileFormData data) onSubmit;

  const ProfileForm({
    super.key,
    required this.initialValues,
    required this.onSubmit,
    this.isSaving = false,
  });

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _photoUrlController;
  late final TextEditingController _bannerUrlController;
  late final TextEditingController _addressController;
  late final TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialValues.displayName);
    _usernameController =
        TextEditingController(text: widget.initialValues.username);
    _phoneController =
        TextEditingController(text: widget.initialValues.phoneNumber);
    _photoUrlController =
        TextEditingController(text: widget.initialValues.photoUrl);
    _bannerUrlController =
        TextEditingController(text: widget.initialValues.bannerUrl);
    _addressController =
        TextEditingController(text: widget.initialValues.address);
    _bioController = TextEditingController(text: widget.initialValues.bio);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _photoUrlController.dispose();
    _bannerUrlController.dispose();
    _addressController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate() || widget.isSaving) return;
    await widget.onSubmit(
      ProfileFormData(
        displayName: _nameController.text.trim(),
        username: _usernameController.text.trim().toLowerCase(),
        phoneNumber: _phoneController.text.trim(),
        photoUrl: _photoUrlController.text.trim(),
        bannerUrl: _bannerUrlController.text.trim(),
        address: _addressController.text.trim(),
        bio: _bioController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'Username',
              prefixIcon: Icon(Icons.alternate_email),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor Telepon / WhatsApp',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _photoUrlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'URL Foto Profil',
              prefixIcon: Icon(Icons.image_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _bannerUrlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'URL Banner Profil',
              prefixIcon: Icon(Icons.panorama_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _bioController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Bio',
              prefixIcon: Icon(Icons.info_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: widget.isSaving ? null : _handleSave,
              child: widget.isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Simpan Perubahan'),
            ),
          ),
        ],
      ),
    );
  }
}