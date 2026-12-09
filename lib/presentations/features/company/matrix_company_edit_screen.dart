import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';
import 'package:matrix_sphere/services/user_profile_service.dart';

class MatrixCompanyEditScreen extends StatefulWidget {
  final UserProfile profile;

  const MatrixCompanyEditScreen({super.key, required this.profile});

  @override
  State<MatrixCompanyEditScreen> createState() => _MatrixCompanyEditScreenState();
}

class _MatrixCompanyEditScreenState extends State<MatrixCompanyEditScreen> {
  final UserProfileService _service = UserProfileService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _roleCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _empIdCtrl;
  late final TextEditingController _statusCtrl;
  late final TextEditingController _startDateCtrl;
  late final TextEditingController _verifStatusCtrl;

  late bool _isActive;
  late bool _isVerifiedByMatrix;
  late bool _isMatrixMember;
  late bool _isAdmin;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _roleCtrl = TextEditingController(text: p.role);
    _deptCtrl = TextEditingController(text: p.department);
    _empIdCtrl = TextEditingController(text: p.employeeId);
    _statusCtrl = TextEditingController(text: p.employmentStatus);
    _startDateCtrl = TextEditingController(text: p.startDate);
    _verifStatusCtrl = TextEditingController(
      text: p.verificationStatus == '-' ? '' : p.verificationStatus,
    );
    _isActive = p.isActive;
    _isVerifiedByMatrix = p.isVerifiedByMatrix;
    _isMatrixMember = p.isMatrixMember;
    _isAdmin = p.isAdmin;
  }

  @override
  void dispose() {
    _roleCtrl.dispose();
    _deptCtrl.dispose();
    _empIdCtrl.dispose();
    _statusCtrl.dispose();
    _startDateCtrl.dispose();
    _verifStatusCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      await _service.updateCompanyFields(
        uid: widget.profile.uid,
        department: _deptCtrl.text,
        employeeId: _empIdCtrl.text,
        employmentStatus: _statusCtrl.text,
        role: _roleCtrl.text,
        startDate: _startDateCtrl.text,
        isActive: _isActive,
        isVerifiedByMatrix: _isVerifiedByMatrix,
        verificationStatus: _verifStatusCtrl.text,
        isMatrixMember: _isMatrixMember,
        isAdmin: _isAdmin,
        verifiedByUid: FirebaseAuth.instance.currentUser?.uid,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan data perusahaan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Keperluan Perusahaan'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Data pribadi (${widget.profile.name}) tidak dapat diedit di Matrix Sphere.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _roleCtrl,
              decoration: const InputDecoration(
                labelText: 'Jabatan / Role Perusahaan',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Role wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deptCtrl,
              decoration: const InputDecoration(
                labelText: 'Departemen',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _empIdCtrl,
              decoration: const InputDecoration(
                labelText: 'ID Karyawan',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _statusCtrl,
              decoration: const InputDecoration(
                labelText: 'Status Kepegawaian',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _startDateCtrl,
              decoration: const InputDecoration(
                labelText: 'Tanggal Mulai (YYYY-MM-DD)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _verifStatusCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan Status Verifikasi',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Akun Aktif'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            SwitchListTile(
              title: const Text('Terverifikasi Matrix'),
              value: _isVerifiedByMatrix,
              onChanged: (v) => setState(() => _isVerifiedByMatrix = v),
            ),
            SwitchListTile(
              title: const Text('Matrix Member'),
              value: _isMatrixMember,
              onChanged: (v) => setState(() => _isMatrixMember = v),
            ),
            SwitchListTile(
              title: const Text('Admin'),
              value: _isAdmin,
              onChanged: (v) => setState(() => _isAdmin = v),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Menyimpan...' : 'Simpan Data Perusahaan'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
    );
  }
}