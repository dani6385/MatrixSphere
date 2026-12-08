// matrixsphere/lib/presentations/screens/edit_user_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/config/profile_config.dart';
import 'package:matrix_sphere/data/repositories/user_profile_repository.dart';
import 'package:matrix_sphere/services/profile_rtdb_service.dart';
import 'package:matrix_sphere/utils/tenure_calculator.dart';
import 'form/edit_profile_form_args.dart';

class EditProfileScreen extends StatefulWidget {
  final EditProfileFormArgs args;

  const EditProfileScreen({
    super.key,
    this.args = const EditProfileFormArgs(
      uid: '',
      initialName: '',
      initialEmployeeId: '',
      initialEmail: '',
      initialPhone: '',
      initialDepartment: '',
      initialRole: '',
      initialEmploymentStatus: '',
      initialAddress: '',
      initialStartDate: null,
      initialPhotoUrl: '',
      initialBannerUrl: '',
    ),
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ProfileRtdbService _service;
  late final UserProfileRepository _repository;

  late final TextEditingController _nameController;
  late final TextEditingController _employeeIdController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _departmentController;
  late final TextEditingController _roleController;
  late final TextEditingController _addressController;

  late String _selectedStatus;
  late DateTime _selectedStartDate;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  bool _isUploadingBanner = false;
  String? _targetUid;

  String _photoUrl = '';
  String _bannerUrl = '';

  @override
  void initState() {
    super.initState();
    _service = ProfileRtdbService();
    _repository = UserProfileRepository(_service);

    final EditProfileFormArgs args = widget.args;
    _targetUid = _service.resolveUid(args.uid);
    _nameController = TextEditingController(text: args.initialName);
    _employeeIdController = TextEditingController(text: args.initialEmployeeId);
    _emailController = TextEditingController(text: args.initialEmail);
    _phoneController = TextEditingController(text: args.initialPhone);
    _departmentController = TextEditingController(text: args.initialDepartment);
    _roleController = TextEditingController(text: args.initialRole);
    _addressController = TextEditingController(text: args.initialAddress);

    _photoUrl = args.initialPhotoUrl.trim();
    _bannerUrl = args.initialBannerUrl.trim();

    _selectedStatus =
        ProfileConfig.employmentStatusOptions.contains(
          args.initialEmploymentStatus,
        )
        ? args.initialEmploymentStatus
        : ProfileConfig.employmentStatusOptions.first;

    _selectedStartDate = args.initialStartDate ?? DateTime.now();
    _loadExistingProfileData();
  }

  Future<void> _loadExistingProfileData() async {
    final String? uid = _targetUid;
    if (uid == null || uid.isEmpty) return;

    // Memuat data dari users/$uid melalui repository
    final Map<dynamic, dynamic>? data = await _repository.loadExistingMember(
      uid,
    );
    if (data == null || !mounted) return;

    setState(() {
      if (_nameController.text.trim().isEmpty && data['name'] != null) {
        _nameController.text = data['name'].toString();
      }
      if (_employeeIdController.text.trim().isEmpty &&
          data['employeeId'] != null) {
        _employeeIdController.text = data['employeeId'].toString();
      }
      if (_emailController.text.trim().isEmpty && data['email'] != null) {
        _emailController.text = data['email'].toString();
      }
      if (_phoneController.text.trim().isEmpty && data['phone'] != null) {
        _phoneController.text = data['phone'].toString();
      }
      if (_departmentController.text.trim().isEmpty &&
          data['department'] != null) {
        _departmentController.text = data['department'].toString();
      }
      if (data['role'] != null && data['role'].toString().trim().isNotEmpty) {
        _roleController.text = data['role'].toString();
      }
      if (_addressController.text.trim().isEmpty && data['address'] != null) {
        _addressController.text = data['address'].toString();
      }
      if (_photoUrl.isEmpty && data['photoUrl'] != null) {
        _photoUrl = data['photoUrl'].toString().trim();
      }
      if (_bannerUrl.isEmpty && data['bannerUrl'] != null) {
        _bannerUrl = data['bannerUrl'].toString().trim();
      }
      if (data['employmentStatus'] != null &&
          ProfileConfig.employmentStatusOptions.contains(
            data['employmentStatus'].toString(),
          )) {
        _selectedStatus = data['employmentStatus'].toString();
      }
      if (widget.args.initialStartDate == null && data['startDate'] != null) {
        final DateTime? parsed = parseIsoDate(data['startDate'].toString());
        if (parsed != null) {
          _selectedStartDate = parsed;
        }
      }
    });
  }

  Future<void> _pickAndUploadMedia({required bool isBanner}) async {
    if (_isUploadingPhoto || _isUploadingBanner || _isSaving) return;

    final String? uid = _targetUid;
    if (uid == null || uid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UID pengguna tidak ditemukan.')),
      );
      return;
    }

    setState(() {
      if (isBanner) {
        _isUploadingBanner = true;
      } else {
        _isUploadingPhoto = true;
      }
    });

    try {
      final String? uploadedUrl = await _repository.uploadMedia(
        uid: uid,
        isBanner: isBanner,
      );
      if (!mounted || uploadedUrl == null) return;

      setState(() {
        if (isBanner) {
          _bannerUrl = uploadedUrl;
        } else {
          _photoUrl = uploadedUrl;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBanner
                ? 'Background profil berhasil diunggah.'
                : 'Foto profil berhasil diunggah.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengunggah gambar: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
          _isUploadingBanner = false;
        });
      }
    }
  }

  Future<void> _pickStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate,
      firstDate: DateTime(2015, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Pilih Tanggal Mulai Bekerja',
    );

    if (picked != null) {
      setState(() {
        _selectedStartDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving || _isUploadingPhoto || _isUploadingBanner) return;
    if (!_formKey.currentState!.validate()) return;

    final String? uid = _targetUid;
    if (uid == null || uid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UID pengguna tidak ditemukan.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Menyimpan ke users/$uid melalui repository
      await _repository.saveWorkerProfile(
        uid: uid,
        name: _nameController.text,
        employeeId: _employeeIdController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        department: _departmentController.text,
        role: _roleController.text,
        employmentStatus: _selectedStatus,
        address: _addressController.text,
        startDate: _selectedStartDate,
        photoUrl: _photoUrl,
        bannerUrl: _bannerUrl,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan profil: $e')));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildMediaSection() {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Container(
                height: 140,
                width: double.infinity,
                color: colors.surfaceContainerHighest,
                child: _bannerUrl.isNotEmpty
                    ? Image.network(
                        _bannerUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          'Background Profil',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: FilledButton.tonalIcon(
                  onPressed: _isUploadingBanner
                      ? null
                      : () => _pickAndUploadMedia(isBanner: true),
                  icon: _isUploadingBanner
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wallpaper_outlined, size: 18),
                  label: Text(
                    _isUploadingBanner ? 'Mengunggah...' : 'Ubah Background',
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: colors.primaryContainer,
                  backgroundImage: _photoUrl.isNotEmpty
                      ? NetworkImage(_photoUrl)
                      : null,
                  child: _photoUrl.isEmpty
                      ? Icon(
                          Icons.person,
                          size: 36,
                          color: colors.onPrimaryContainer,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Foto Profil & Background',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Gambar dikompres otomatis sebelum diunggah ke ImgBB.',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _isUploadingPhoto
                            ? null
                            : () => _pickAndUploadMedia(isBanner: false),
                        icon: _isUploadingPhoto
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.camera_alt_outlined, size: 18),
                        label: Text(
                          _isUploadingPhoto
                              ? 'Mengunggah...'
                              : 'Pilih Foto Profil',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _employeeIdController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    _roleController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil & Data Pekerja'),
        actions: [
          IconButton(
            tooltip: 'Simpan',
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            onPressed: _isSaving ? null : _saveProfile,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildMediaSection(),
            const SizedBox(height: 20),
            const Text(
              'Data Kepegawaian',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _employeeIdController,
              decoration: const InputDecoration(
                labelText: 'NIP / ID Karyawan',
                hintText: 'Contoh: EMP-2026-001',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _departmentController,
              decoration: const InputDecoration(
                labelText: 'Departemen / Divisi',
                hintText: 'Contoh: Operasional / Teknisi / IT',
                prefixIcon: Icon(Icons.apartment_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _roleController,
              decoration: const InputDecoration(
                labelText: 'Jabatan / Peran',
                prefixIcon: Icon(Icons.work_outline),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Jabatan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status Kepegawaian',
                prefixIcon: Icon(Icons.assignment_ind_outlined),
                border: OutlineInputBorder(),
              ),
              items: ProfileConfig.employmentStatusOptions
                  .map(
                    (status) => DropdownMenuItem<String>(
                      value: status,
                      child: Text(status),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedStatus = value);
                }
              },
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _pickStartDate,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal Mulai Bekerja',
                  prefixIcon: Icon(Icons.event_available_outlined),
                  border: OutlineInputBorder(),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatIndonesianDate(_selectedStartDate),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Format sistem: ${formatDateToIso(_selectedStartDate)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _pickStartDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: const Text('Ubah'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Informasi Pribadi & Kontak',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'No. Telepon / WhatsApp',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat Domisili',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveProfile,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Data Pekerja'),
            ),
          ],
        ),
      ),
    );
  }

  String formatIndonesianDate(DateTime selectedStartDate) {
    const List<String> months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${selectedStartDate.day} ${months[selectedStartDate.month - 1]} ${selectedStartDate.year}';
  }
}
