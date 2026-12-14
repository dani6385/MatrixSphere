import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MatrixProfileBody extends StatelessWidget {
  final User? user;
  final Map<String, dynamic> profileData;
  final bool isOwner;
  final VoidCallback? onEditEmployment;
  final VoidCallback? onLogout;

  const MatrixProfileBody({
    super.key,
    required this.user,
    required this.profileData,
    this.isOwner = false,
    this.onEditEmployment,
    this.onLogout,
  });

  String _readString(List<String> keys, {String fallback = '-'}) {
    for (final key in keys) {
      final val = profileData[key];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return fallback;
  }

  bool _readBool(List<String> keys) {
    for (final key in keys) {
      final val = profileData[key];
      if (val is bool) return val;
      if (val is String) {
        final lower = val.trim().toLowerCase();
        if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      }
    }
    return false;
  }

  String _formatTimestamp(List<String> keys) {
    for (final key in keys) {
      final val = profileData[key];
      if (val == null) continue;
      if (val is int && val > 0) {
        return DateTime.fromMillisecondsSinceEpoch(val).toLocal().toString();
      }
      if (val is num && val.toInt() > 0) {
        return DateTime.fromMillisecondsSinceEpoch(val.toInt())
            .toLocal()
            .toString();
      }
      if (val is String && val.trim().isNotEmpty) {
        final parsed = int.tryParse(val.trim());
        if (parsed != null && parsed > 0) {
          return DateTime.fromMillisecondsSinceEpoch(parsed)
              .toLocal()
              .toString();
        }
        return val.trim();
      }
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final username = _readString(['username'], fallback: 'Belum diatur');
    final phone = _readString(
      ['phoneNumber', 'phone', 'wa'],
      fallback: user?.phoneNumber ?? 'Belum diatur',
    );
    final address = _readString(
      ['address', 'alamat'],
      fallback: 'Belum ada alamat tersimpan',
    );
    final bio = _readString(
      ['bio', 'note'],
      fallback: 'Belum ada bio',
    );

    final roleText = _readString(
      ['role', 'jabatan', 'roleLabel'],
      fallback: 'Staf / Karyawan',
    );
    final employmentStatus = _readString(
      ['status', 'employmentStatus', 'statusKepegawaian'],
      fallback: 'Aktif',
    );
    final matrixVerification = _readString(
      ['matrixVerification', 'verifikasiMatrix'],
      fallback: _readBool(['isMatrixVerified', 'matrixVerified'])
          ? 'Terverifikasi'
          : 'Belum',
    );
    final verifiedBy = _readString(
      ['verifiedBy', 'diverifikasiOleh'],
      fallback: '-',
    );
    final verifiedAt = _formatTimestamp([
      'verifiedAt',
      'waktuVerifikasi',
    ]);

    final flags = <String>[
      if (_readBool(['isMatrixMember', 'is_matrix_member'])) 'isMatrixMember',
      if (_readBool(['isShopMember', 'is_shop_member'])) 'isShopMember',
      if (_readBool(['isAdmin', 'is_admin'])) 'isAdmin',
    ];

    final canEditEmployment = isOwner && onEditEmployment != null;

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Bagian Kepegawaian (bisa diubah oleh owner saja)
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Informasi Kepegawaian',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              if (canEditEmployment)
                TextButton.icon(
                  onPressed: onEditEmployment,
                  icon: const Icon(Icons.work_outline, size: 18),
                  label: const Text('Ubah Jabatan'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.badge_outlined,
                  label: 'Jabatan / Role',
                  value: roleText,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.verified_user_outlined,
                  label: 'Status Kepegawaian',
                  value: employmentStatus,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.shield_outlined,
                  label: 'Verifikasi Matrix',
                  value: matrixVerification,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.person_pin_outlined,
                  label: 'Diverifikasi Oleh',
                  value: verifiedBy,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.schedule,
                  label: 'Waktu Verifikasi',
                  value: verifiedAt,
                ),
                if (flags.isNotEmpty) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: flags
                            .map(
                              (flag) => Chip(
                                label: Text(flag),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Bagian Informasi Pribadi (read-only / tidak bisa diedit)
          const Text(
            'Informasi Pribadi',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.alternate_email,
                  label: 'Username',
                  value: username,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user?.email ?? _readString(['email'], fallback: '-'),
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.phone_outlined,
                  label: 'Nomor Telepon / WA',
                  value: phone,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: address,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.info_outline,
                  label: 'Bio',
                  value: bio,
                ),
              ],
            ),
          ),

          if (canEditEmployment) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: onEditEmployment,
                icon: const Icon(Icons.work_outline),
                label: const Text('Ubah Data Kepegawaian'),
              ),
            ),
          ],

          if (onLogout != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onLogout,
                icon: Icon(Icons.logout, color: Colors.red.shade700),
                label: Text(
                  'Keluar dari Akun',
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(
        label,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    );
  }
}