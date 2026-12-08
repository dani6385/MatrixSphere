import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ShopEditProfileScreen extends StatefulWidget {
  final String? uid;

  const ShopEditProfileScreen({super.key, this.uid});

  @override
  State<ShopEditProfileScreen> createState() => _ShopEditProfileScreenState();
}

class _ShopEditProfileScreenState extends State<ShopEditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _employeeIdController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  String _selectedStatus = 'Aktif';
  DateTime _selectedStartDate = DateTime(2026, 11, 24);
  bool _isMatrixWorker = false;
  bool _isLoading = true;
  bool _isSaving = false;

  String get _targetUid {
    final passed = widget.uid?.trim() ?? '';
    if (passed.isNotEmpty) return passed;
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  @override
  void initState() {
    super.initState();
    _loadUserAndMatrixData();
  }

  Future<void> _loadUserAndMatrixData() async {
    final uid = _targetUid;
    if (uid.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final snapshot = await _db.child('users/$uid').get();
      if (!mounted) return;

      if (snapshot.exists && snapshot.value is Map) {
        final data = Map<dynamic, dynamic>.from(snapshot.value as Map);

        final hasMatrixFlag = data['isMatrixMember'] == true;
        final hasWorkerFields =
            (data['employeeId']?.toString().trim().isNotEmpty ?? false) ||
            (data['department']?.toString().trim().isNotEmpty ?? false) ||
            (data['startDate']?.toString().trim().isNotEmpty ?? false);

        _isMatrixWorker = hasMatrixFlag || hasWorkerFields;

        _nameController.text = (data['name'] ?? '').toString();
        _emailController.text =
            (data['email'] ?? FirebaseAuth.instance.currentUser?.email ?? '')
                .toString();
        _phoneController.text = (data['phone'] ?? '').toString();
        _addressController.text = (data['address'] ?? '').toString();

        if (_isMatrixWorker) {
          _employeeIdController.text = (data['employeeId'] ?? '').toString();
          _departmentController.text = (data['department'] ?? '').toString();
          _roleController.text = (data['role'] ?? '').toString();
          final status = (data['employmentStatus'] ?? '').toString().trim();
          if (status.isNotEmpty) _selectedStatus = status;

          final rawStart = data['startDate']?.toString() ?? '';
          final parsedDate = DateTime.tryParse(rawStart);
          if (parsedDate != null) {
            _selectedStartDate = DateTime(
              parsedDate.year,
              parsedDate.month,
              parsedDate.day,
            );
          }
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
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

  String _formatIsoDate(DateTime d) {
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${d.year}-$mm-$dd';
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final uid = _targetUid;
    if (uid.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'isShopMember': true,
        'updatedAt': ServerValue.timestamp,
      };

      if (_isMatrixWorker) {
        payload.addAll({
          'isMatrixMember': true,
          'employeeId': _employeeIdController.text.trim(),
          'department': _departmentController.text.trim(),
          'role': _roleController.text.trim(),
          'employmentStatus': _selectedStatus,
          'startDate': _formatIsoDate(_selectedStartDate),
        });
      }

      await _db.child('users/$uid').update(payload);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Shop Sphere')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_isMatrixWorker) ...[
              const Card(
                child: ListTile(
                  leading: Icon(Icons.verified_user_outlined),
                  title: Text('Terdeteksi di Lingkungan Matrix'),
                  subtitle: Text(
                    'Data kepegawaian & tanggal mulai bekerja disinkronkan ke profil.',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _employeeIdController,
                decoration: const InputDecoration(
                  labelText: 'NIP / ID Karyawan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _departmentController,
                decoration: const InputDecoration(
                  labelText: 'Departemen / Divisi',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roleController,
                decoration: const InputDecoration(
                  labelText: 'Jabatan / Peran',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(4),
                ),
                leading: const Icon(Icons.event_available_outlined),
                title: const Text('Tanggal Mulai Bekerja'),
                subtitle: Text(_formatIsoDate(_selectedStartDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _pickStartDate,
              ),
              const SizedBox(height: 20),
            ],
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telepon / WhatsApp',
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
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveProfile,
              icon: const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Profil'),
            ),
          ],
        ),
      ),
    );
  }
}