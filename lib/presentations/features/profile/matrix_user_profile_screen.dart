import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';
import 'package:matrix_sphere/presentations/features/company/matrix_company_edit_screen.dart';
import 'package:matrix_sphere/services/user_profile_service.dart';


class MatrixUserProfileScreen extends StatefulWidget {
  final String? targetUid;

  const MatrixUserProfileScreen({super.key, this.targetUid});

  @override
  State<MatrixUserProfileScreen> createState() => _MatrixUserProfileScreenState();
}

class _MatrixUserProfileScreenState extends State<MatrixUserProfileScreen> {
  final UserProfileService _service = UserProfileService();

  UserProfile? _profile;
  bool _loading = true;
  String? _error;

  String get _activeUid {
    final t = widget.targetUid?.trim() ?? '';
    if (t.isNotEmpty) return t;
    return FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
  }

  @override
  void initState() {
    super.initState();
    _load(showLoading: true);
  }

  Future<void> _load({bool showLoading = false}) async {
    final uid = _activeUid;
    if (uid.isEmpty) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Sesi pengguna tidak ditemukan.';
        });
      }
      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final data = await _service.fetchProfile(uid);
      if (!mounted) return;
      setState(() {
        _profile = data;
        _loading = false;
        _error = data == null ? 'Profil UID "$uid" belum tersedia.' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat profil: $e';
      });
    }
  }

  Future<void> _openCompanyEdit(UserProfile profile) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MatrixCompanyEditScreen(profile: profile),
      ),
    );
    if (saved == true && mounted) {
      await _load(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data perusahaan berhasil diperbarui.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Matrix Sphere'),
        actions: [
          if (profile != null)
            IconButton(
              tooltip: 'Edit Data Perusahaan',
              onPressed: () => _openCompanyEdit(profile),
              icon: const Icon(Icons.edit_note_rounded),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(showLoading: false),
        child: _loading && profile == null
            ? const Center(child: CircularProgressIndicator())
            : _error != null && profile == null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Center(
                        child: FilledButton(
                          onPressed: () => _load(showLoading: true),
                          child: const Text('Muat Ulang'),
                        ),
                      ),
                    ],
                  )
                : profile == null
                    ? const SizedBox.shrink()
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 28,
                              backgroundImage: profile.photoUrl.isNotEmpty
                                  ? NetworkImage(profile.photoUrl)
                                  : null,
                              child: profile.photoUrl.isEmpty
                                  ? const Icon(Icons.person_rounded)
                                  : null,
                            ),
                            title: Text(
                              profile.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text('UID: ${profile.uid}'),
                            trailing: Chip(
                              label: Text(profile.isActive ? 'Aktif' : 'Nonaktif'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.lock_outline_rounded, size: 18),
                                      SizedBox(width: 8),
                                      Text(
                                        'Data Pribadi (Terkunci di Matrix)',
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  const Divider(),
                                  _row('Email', profile.email.isEmpty ? '-' : profile.email),
                                  _row('Telepon', profile.phone.isEmpty ? '-' : profile.phone),
                                  _row('Alamat', profile.address.isEmpty ? '-' : profile.address),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Keperluan Perusahaan',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const Divider(),
                                  _row('Role', profile.role),
                                  _row('Departemen', profile.department.isEmpty ? '-' : profile.department),
                                  _row('ID Karyawan', profile.employeeId.isEmpty ? '-' : profile.employeeId),
                                  _row('Status Kerja', profile.employmentStatus.isEmpty ? '-' : profile.employmentStatus),
                                  _row('Tanggal Mulai', profile.startDate.isEmpty ? '-' : profile.startDate),
                                  _row('Verifikasi Matrix', profile.isVerifiedByMatrix ? 'Terverifikasi' : 'Belum'),
                                  _row('Matrix Member', profile.isMatrixMember ? 'Ya' : 'Tidak'),
                                  _row('Admin', profile.isAdmin ? 'Ya' : 'Tidak'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: () => _openCompanyEdit(profile),
                            icon: const Icon(Icons.business_center_outlined),
                            label: const Text('Edit Keperluan Perusahaan'),
                          ),
                        ],
                      ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}