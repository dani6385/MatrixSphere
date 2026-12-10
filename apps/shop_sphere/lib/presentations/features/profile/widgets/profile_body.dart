import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileBody extends StatelessWidget {
  final User? user;
  final Map<String, dynamic> profileData;
  final VoidCallback? onEditProfile;
  final VoidCallback? onLogout;

  const ProfileBody({
    super.key,
    required this.user,
    required this.profileData,
    this.onEditProfile,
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

  @override
  Widget build(BuildContext context) {
    final fullName = _readString(
      ['fullName', 'name', 'displayName', 'username'],
      fallback: user?.displayName ?? 'Pengguna',
    );
    final statusText = _readString(
      ['status', 'accountStatus'],
      fallback: 'Aktif',
    );
    final roleText = _readString(
      ['role', 'roleLabel', 'jabatan'],
      fallback: 'Staf / Karyawan',
    );
    final coverUrl = _readString(['coverUrl', 'bannerUrl'], fallback: '');
    final avatarUrl = _readString(
      ['photoUrl', 'avatarUrl', 'avatar'],
      fallback: user?.photoURL ?? '',
    );

    final flags = <String>[
      if (_readBool(['isShopMember', 'is_shop_member'])) 'isShopMember',
      if (_readBool(['isAdmin', 'is_admin'])) 'isAdmin',
      if (_readBool(['isMatrixMember', 'is_matrix_member'])) 'isMatrixMember',
    ];

    final uid = user?.uid ?? _readString(['uid'], fallback: '-');
    final email = user?.email ?? _readString(['email'], fallback: '-');
    final phone = _readString(
      ['phoneNumber', 'phone', 'wa'],
      fallback: user?.phoneNumber ?? '-',
    );
    final address = _readString(['address', 'alamat'], fallback: '-');
    final matrixVerified = _readString(
      ['matrixVerification', 'verifikasiMatrix'],
      fallback: _readBool(['isMatrixVerified', 'matrixVerified'])
          ? 'Terverifikasi'
          : 'Belum',
    );
    final verificationStatus = _readString(
      ['verificationStatus', 'statusVerifikasi'],
      fallback: '-',
    );
    final verifiedBy = _readString(
      ['verifiedBy', 'diverifikasiOleh'],
      fallback: '-',
    );
    final verifiedAt = _readString(
      ['verifiedAt', 'waktuVerifikasi'],
      fallback: '-',
    );

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner + Avatar + Tombol Edit Profil
            Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 210,
                  width: double.infinity,
                  child: coverUrl.isNotEmpty
                      ? Image.network(coverUrl, fit: BoxFit.cover)
                      : Container(
                          color: const Color(0xFF232227),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.photo_outlined,
                            size: 42,
                            color: Colors.white54,
                          ),
                        ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(Icons.edit, color: Colors.white),
                      onPressed: onEditProfile,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: -44,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Color(0xFF121214),
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: Colors.grey.shade800,
                      backgroundImage:
                          avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl.isEmpty
                          ? const Icon(Icons.person, size: 42, color: Colors.white)
                          : null,
                    ),
                  ),
                ),
              ],
            ),

            // Tombol kapsul Edit Profil sejajar bagian bawah avatar
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onEditProfile != null)
                    FilledButton.tonalIcon(
                      onPressed: onEditProfile,
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit Profil'),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Nama, Status, Role, dan Flag Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          fullName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          statusText,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Role: $roleText',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  if (flags.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: flags
                          .map(
                            (flag) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Text(
                                flag,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Kartu Informasi Pribadi
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B1B1E),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Informasi Pribadi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1, color: Colors.white12),
                        const SizedBox(height: 12),
                        _DetailRow(label: 'UID', value: uid),
                        _DetailRow(label: 'Email', value: email),
                        _DetailRow(label: 'No. Telepon', value: phone),
                        _DetailRow(label: 'Alamat', value: address),
                        _DetailRow(
                          label: 'Verifikasi Matrix',
                          value: matrixVerified,
                        ),
                        _DetailRow(
                          label: 'Status Verifikasi',
                          value: verificationStatus,
                        ),
                        _DetailRow(
                          label: 'Diverifikasi Oleh',
                          value: verifiedBy,
                        ),
                        _DetailRow(
                          label: 'Waktu Verifikasi',
                          value: verifiedAt,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),

                  if (onLogout != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: onLogout,
                        icon: Icon(Icons.logout, color: Colors.red.shade400),
                        label: Text(
                          'Keluar dari Akun',
                          style: TextStyle(color: Colors.red.shade400),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade300,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}